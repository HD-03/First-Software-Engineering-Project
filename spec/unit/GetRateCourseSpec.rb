require "rspec"
require "rack/test"

require_relative "../../app"

RSpec.describe "Rate Course App" do
  include Rack::Test::Methods

  def app
    Sinatra::Application
  end

  describe "GET /rateCourse" do
    it "loads ok'" do
      get "/rateCourse"
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Rate a Course")
    end
  end
end
