require "rspec"
require "rack/test"

require_relative "../../app"

RSpec.describe "Suspended Page" do
  include Rack::Test::Methods

  def app
    Sinatra::Application
  end

  describe "GET /SuspendedPage" do
    it "loads ok" do
      get "/SuspendedPage"
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Suspended Page")
    end
  end
end
