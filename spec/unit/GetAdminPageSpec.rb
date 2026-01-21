require "rspec"
require "rack/test"

require_relative "../../app"

RSpec.describe "Admin Page" do
  include Rack::Test::Methods

  def app
    Sinatra::Application
  end

  describe "GET /adminPage" do
    it "loads ok" do
      get "/adminPage"
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Admin Page")
    end

    it "returns users who are suspended" do
      get "/adminPage"
      expect(last_response.body).to include("Suspended Users")
      expect(last_response.body).to include("User1")
    end

    it "returns users who have requested an email change" do
      get "/adminPage"
      expect(last_response.body).to include("Users Requesting Email Change")
      expect(last_response.body).to include("User2")
    end

    it "returns users who have requested a password change" do
      get "/adminPage"
      expect(last_response.body).to include("Users Requesting Password Change")
      expect(last_response.body).to include("User3")
    end
  end
end
