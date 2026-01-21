require "rspec"
require "rack/test"
require_relative "../../app"

RSpec.describe "Moderator Page" do
  include Rack::Test::Methods

  def app
    Sinatra::Application
  end

  describe "GET /moderatorPage" do
    it "loads ok'" do
      get "/moderatorPage"
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Moderator Page")
    end
  end
end
