class GenerateMatchResultCardJob < ApplicationJob
  queue_as :default
  RESULT_CARD_SELECTOR = ".result-card"

  def perform(match_id)
    match = Match.includes(tournament: :league, pair1: {}, pair2: {}, match_sets: {}).find(match_id)
    return unless match.completed? && match.pair1.present? && match.pair2.present?

    urls = result_card_urls(match)

    tmp_path = Rails.root.join("tmp", "result_card_#{match.id}_#{Time.current.to_i}.png").to_s

    HeadlessBrowser.launch do |browser|
      capture_result_card(browser, urls, tmp_path)
    end

    File.open(tmp_path) do |file|
      match.result_card_image.attach(
        io: file,
        filename: "result_card_#{match.id}.png",
        content_type: "image/png"
      )
    end

    broadcast_online_update(match.tournament)

    tg = match.tournament.league.league_telegram_setting
    if match.tournament.send_match_results_to_telegram? && tg&.chat_id.present?
      TelegramBotService.send_photo(chat_id: tg.chat_id, thread_id: tg.match_results_thread_id, image_path: tmp_path)
    end
  ensure
    FileUtils.rm_f(tmp_path) if tmp_path
  end

  private

  def capture_result_card(browser, urls, tmp_path)
    last_error = nil

    urls.each do |url|
      begin
        HeadlessBrowser.visit(browser, url)
        rect = result_card_rect(browser)
        raise "Result card element not found at #{url}" unless rect

        browser.screenshot(
          path: tmp_path,
          clip: { x: rect["x"].to_i, y: rect["y"].to_i, width: rect["w"].to_i, height: rect["h"].to_i }
        )
        return
      rescue => e
        last_error = e
        Rails.logger.warn("GenerateMatchResultCardJob: failed to render #{url}: #{e.class}: #{e.message}")
      end
    end

    raise(last_error || "Failed to render result card")
  end

  def result_card_rect(browser)
    browser.evaluate(
      "(() => { const el = document.querySelector('#{RESULT_CARD_SELECTOR}'); " \
      "if (!el) return null; const r = el.getBoundingClientRect(); " \
      "return { x: r.x, y: r.y, w: r.width, h: r.height }; })()"
    )
  end

  def result_card_urls(match)
    protocol = Rails.env.production? ? "https" : "http"
    result_card_hosts.map do |host|
      Rails.application.routes.url_helpers.result_card_tournament_match_url(
        match.tournament_id,
        match.id,
        host: host,
        protocol: protocol,
        source: 1
      )
    end
  end

  def result_card_hosts
    return [ "localhost:3000" ] unless Rails.env.production?

    hosts = []
    hosts << ENV["APP_HOST"].presence
    hosts << ENV["APP_INTERNAL_HOST"].presence
    hosts << ENV["HEROKU_APP_HOST"].presence
    hosts << "#{ENV['HEROKU_APP_NAME']}.herokuapp.com" if ENV["HEROKU_APP_NAME"].present?
    hosts.compact.uniq
  end

  def broadcast_online_update(tournament)
    data = Tournaments::MatchData.new(tournament)
    Turbo::StreamsChannel.broadcast_update_to(
      "tournament_#{tournament.id}_online",
      target: "tournament_matches",
      partial: "tournaments/online_matches",
      locals: data.to_locals
    )
  end
end
