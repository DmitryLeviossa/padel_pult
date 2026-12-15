module PublicLinkPreview
  extend ActiveSupport::Concern

  # Messengers fetch a shared link without a session. Answer them with the public card.
  PREVIEW_BOT = /
    TelegramBot | Twitterbot | facebookexternalhit | Facebot |
    WhatsApp | Slackbot | LinkedInBot | Discordbot |
    SkypeUriPreview | vkShare | Viber | Iframely | Applebot |
    Embedly | Pinterest | redditbot | OdklBot | Google-PageRenderer
  /ix

  included do
    prepend_before_action :render_public_link_preview
  end

  private

  def render_public_link_preview
    return unless link_preview_bot?
    return unless request.get? || request.head?
    return unless request.format.html?

    metadata = public_link_metadata
    return if metadata == :skip

    if metadata.nil?
      render file: Rails.root.join("public/404.html"), layout: false, status: :not_found
      return
    end

    @share_metadata = metadata
    render template: "public_links/preview", layout: "share"
  end

  def link_preview_bot?
    request.user_agent.to_s.match?(PREVIEW_BOT)
  end

  def public_link_metadata
    case [ controller_path, action_name ]
    when [ "dashboard", "index" ]
      ShareMetadata.for_app(self)
    when [ "leagues", "show" ]
      league = League.includes(:owner, logo_attachment: :blob).find_by(id: params[:id])
      league && ShareMetadata.for_league(league, self)
    when [ "tournaments", "show" ]
      tournament = preview_tournament
      tournament && ShareMetadata.for_tournament(tournament, self, page_url: tournament_url(tournament))
    when [ "tournaments", "online" ]
      tournament = preview_tournament
      tournament && ShareMetadata.for_tournament(tournament, self, page_url: online_tournament_url(tournament))
    else
      :skip
    end
  end

  def preview_tournament
    Tournament.includes(:club, league: { logo_attachment: :blob }, club: { logo_attachment: :blob })
              .find_by(id: params[:id])
  end
end
