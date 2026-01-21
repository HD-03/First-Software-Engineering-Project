require "rspec"
require "rack/test"
require_relative "../../app"

RSpec.describe "Manager Page" do
  include Rack::Test::Methods

  def app
    Sinatra::Application
  end

  describe "GET /managerPage" do
    it "loads ok'" do
      get "/managerPage"
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Manager Page")
    end
  end
end
