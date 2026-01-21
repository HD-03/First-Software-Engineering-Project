require "rspec"
require "rack/test"

require_relative "../../app"

RSpec.describe "Suggest Course App" do
  include Rack::Test::Methods

  def app
    Sinatra::Application
  end

  describe "GET /suggestCourse" do
    it "loads ok'" do
      get "/suggestCourse"
      expect(last_response.status).to eq(200)
      expect(last_response.body).to include("Suggest a Course")
    end
  end
end
