require "rails_helper"

RSpec.describe "Admin::Clubs", type: :request do
  let(:admin) { create(:user, id: 1) }
  let(:other) { create(:user) }

  describe "POST /admin/clubs" do
    context "as admin" do
      before { sign_in admin }

      it "creates a club and redirects to the admin page" do
        expect {
          post admin_clubs_path, params: { club: { name: "Padel House", address: "ул. Ленина, 1" } }
        }.to change(Club, :count).by(1)

        club = Club.order(:id).last
        expect(club.name).to eq("Padel House")
        expect(club.address).to eq("ул. Ленина, 1")
        expect(response).to redirect_to(admin_leagues_path(tab: "clubs"))
        follow_redirect!
        expect(response.body).to include("Клуб создан.")
        expect(response.body).to include("Padel House")
      end

      it "attaches a logo" do
        logo = Rack::Test::UploadedFile.new(Rails.root.join("spec/fixtures/files/test_image.png"), "image/png")

        post admin_clubs_path, params: { club: { name: "Logo Club", logo: logo } }

        expect(Club.order(:id).last.logo).to be_attached
      end

      it "does not create a club without a name" do
        expect {
          post admin_clubs_path, params: { club: { name: "" } }
        }.not_to change(Club, :count)

        expect(response).to redirect_to(admin_leagues_path(tab: "clubs"))
        expect(flash[:alert]).to be_present
      end
    end

    context "as non-admin" do
      before do
        admin
        sign_in other
      end

      it "redirects to root" do
        post admin_clubs_path, params: { club: { name: "Nope" } }
        expect(response).to redirect_to(root_path)
        expect(Club.where(name: "Nope")).to be_empty
      end
    end

    context "as guest" do
      it "redirects to sign in" do
        post admin_clubs_path, params: { club: { name: "Nope" } }
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
end
