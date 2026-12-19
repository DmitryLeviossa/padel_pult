require "rails_helper"

RSpec.describe "Public link metadata", type: :request do
  let(:bot) { { "User-Agent" => "TelegramBot (like TwitterBot)" } }
  let(:owner) { create(:user, first_name: "Анна", last_name: "Иванова") }
  let(:league) { create(:league, owner: owner, name: "Вечерняя лига", description: "Играем по четвергам") }
  let(:club) { create(:club, name: "Корт Север") }
  let(:tournament) do
    create(:tournament, :registration, league: league, club: club, name: "Кубок апреля", description: "Открытый турнир")
  end

  def share_tags(body)
    Nokogiri::HTML(body).css("meta").each_with_object({}) do |tag, tags|
      key = tag["property"] || tag["name"]
      tags[key] = tag["content"] if key
    end
  end

  def attach_png(attachment, filename)
    File.open(Rails.root.join("public/icon.png")) do |file|
      attachment.attach(io: file, filename: filename, content_type: "image/png")
    end
  end

  describe "GET /" do
    it "describes the application when a messenger fetches the root" do
      get root_path, headers: bot

      expect(response).to have_http_status(:ok)
      tags = share_tags(response.body)
      expect(tags["og:title"]).to eq("ПАДЕЛ Пульт")
      expect(tags["og:description"]).to eq(ShareMetadata::APP_DESCRIPTION)
      expect(tags["description"]).to eq(ShareMetadata::APP_DESCRIPTION)
      expect(tags["og:url"]).to eq(root_url)
      expect(tags["og:image"]).to eq("#{request.base_url}/icon.png")
      expect(tags["twitter:card"]).to eq("summary")
    end

    it "keeps the root behind sign in for a browser" do
      get root_path

      expect(response).to redirect_to(new_user_session_path)
    end

    it "keeps the root behind sign in for a mobile browser" do
      get root_path, headers: {
        "User-Agent" => "Mozilla/5.0 (iPhone; CPU iPhone OS 16_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.6 Mobile/15E148 Safari/604.1",
        "Accept" => "text/html,application/xhtml+xml"
      }

      expect(response).to redirect_to(new_user_session_path)
    end

    it "describes the application on the sign-in page" do
      get new_user_session_path

      expect(share_tags(response.body)["og:description"]).to eq(ShareMetadata::APP_DESCRIPTION)
    end
  end

  describe "GET /leagues/:id" do
    it "describes the league when a messenger fetches the link" do
      create(:tournament, :registration, league: league)
      get league_path(league), headers: { "User-Agent" => "WhatsApp/2.23.20.0" }

      expect(response).to have_http_status(:ok)
      tags = share_tags(response.body)
      expect(tags["og:title"]).to eq("Вечерняя лига")
      expect(tags["og:description"]).to include("Играем по четвергам")
      expect(tags["og:description"]).to include("Организатор: Анна Иванова")
      expect(tags["og:description"]).to include("1 турнир")
      expect(tags["og:description"]).not_to include(owner.email)
      expect(tags["og:url"]).to eq(league_url(league))
      expect(tags["og:image"]).to eq("#{request.base_url}/icon.png")
      expect(response.body).not_to include("Участники")
      expect(Nokogiri::HTML(response.body).at("title").text).to eq("Вечерняя лига — ПАДЕЛ Пульт")
    end

    it "uses the league description when the text is empty" do
      league.update!(description: "")
      get league_path(league), headers: bot

      expect(share_tags(response.body)["og:description"]).to include("Лига по паделу «Вечерняя лига»")
    end

    it "uses the league logo as the preview image" do
      attach_png(league.logo, "logo.png")

      get league_path(league), headers: bot

      expect(share_tags(response.body)["og:image"]).to include("/rails/active_storage/blobs/")
    end

    it "does not publish the organizer email when the name is blank" do
      owner.update!(first_name: nil, last_name: nil)
      get league_path(league), headers: bot

      expect(share_tags(response.body)["og:description"]).not_to include(owner.email)
    end

    it "returns not found for a missing league" do
      get league_path(0), headers: bot

      expect(response).to have_http_status(:not_found)
    end

    it "keeps the same card on the page a member opens" do
      sign_in owner
      get league_path(league)

      expect(response).to have_http_status(:ok)
      expect(share_tags(response.body)["og:title"]).to eq("Вечерняя лига")
      expect(share_tags(response.body)["og:description"]).to include("Играем по четвергам")
      expect(response.body).to include("Участники")
      expect(Nokogiri::HTML(response.body).at("title").text).to eq("Вечерняя лига — ПАДЕЛ Пульт")
    end

    it "still asks a visitor to sign in" do
      get league_path(league)

      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe "GET /tournaments/:id" do
    it "describes the tournament when a messenger fetches the link" do
      get tournament_path(tournament), headers: bot

      expect(response).to have_http_status(:ok)
      tags = share_tags(response.body)
      expect(tags["og:title"]).to eq("Кубок апреля")
      expect(tags["og:description"]).to include("Открытый турнир")
      expect(tags["og:description"]).to include("Лига «Вечерняя лига»")
      expect(tags["og:description"]).to include("Корт Север")
      expect(tags["og:description"]).to include("Олимпийский")
      expect(tags["og:description"]).to include("Регистрация")
      expect(tags["og:url"]).to eq(tournament_url(tournament))
      expect(response.body).not_to include(owner.email)
      expect(Nokogiri::HTML(response.body).at("title").text).to eq("Кубок апреля — ПАДЕЛ Пульт")
    end

    it "uses the league logo, then the club logo" do
      attach_png(club.logo, "club.png")
      get tournament_path(tournament), headers: bot
      club_image = share_tags(response.body)["og:image"]

      attach_png(league.logo, "league.png")
      get tournament_path(tournament), headers: bot
      league_image = share_tags(response.body)["og:image"]

      expect(club_image).to include("/rails/active_storage/blobs/")
      expect(league_image).to include("/rails/active_storage/blobs/")
      expect(league_image).not_to eq(club_image)
    end

    it "keeps the same card on the page a member opens" do
      sign_in owner
      get tournament_path(tournament)

      expect(response).to have_http_status(:ok)
      expect(share_tags(response.body)["og:title"]).to eq("Кубок апреля")
      expect(response.body).to include("Макс. участников")
    end

    it "still asks a visitor to sign in" do
      get tournament_path(tournament)

      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe "GET /tournaments/:id/online" do
    let(:tournament) { create(:tournament, :active, league: league, club: club, name: "Кубок апреля") }

    it "describes the tournament on the public screen" do
      get online_tournament_path(tournament)

      tags = share_tags(response.body)
      expect(response).to have_http_status(:ok)
      expect(tags["og:title"]).to eq("Кубок апреля")
      expect(tags["og:description"]).to include("Лига «Вечерняя лига»")
      expect(tags["og:description"]).to include("Активный")
      expect(tags["og:url"]).to eq(online_tournament_url(tournament))
      expect(response.body).to include("Основной турнир")
    end

    it "describes the tournament when a messenger fetches the screen link" do
      get online_tournament_path(tournament), headers: bot

      expect(share_tags(response.body)["og:url"]).to eq(online_tournament_url(tournament))
      expect(share_tags(response.body)["og:title"]).to eq("Кубок апреля")
    end
  end

  describe "a long description" do
    it "keeps the preview text short" do
      league.update!(description: "А" * 400)
      get league_path(league), headers: bot

      description = share_tags(response.body)["og:description"]
      expect(description.length).to be <= ShareMetadata::DESCRIPTION_LIMIT
      expect(description).to end_with("…")
    end
  end
end
