require "rspec"
require "rack/test"

require_relative "../../app"

RSpec.describe "Unsuspend Page" do
  include Rack::Test::Methods

  def app
    Sinatra::Application
  end

  describe "GET /UnsuspendPage" do
    it "loads ok" do
      get "/UnsuspendPage"
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Unsuspend Page")
    end

    it "returns users who are suspended" do
      get "/UnsuspendPage"
      expect(last_response.body).to include("Suspended Users")
      expect(last_response.body).to include("User1")
    end
  end
end
