require "rspec"
require "rack/test"

require_relative "../../app"

RSpec.describe "Update Email Form" do
  include Rack::Test::Methods

  def app
    Sinatra::Application
  end

  describe "GET /updateEmailForm" do
    it "returns a 200 status code" do
      get "/updateEmailForm"
      expect(last_response.status).to eq(200)
    end

    it "displays the update email form" do
      get "/updateEmailForm"
      expect(last_response.body).to include("<form method=\"POST\" action=\"/updateEmail\">")
    end

    it "retrieves a list of users who have requested email changes" do
      expect(DB[:Users]).to receive(:filter).with(hasRequestedEmailChange: true)
      get "/updateEmailForm"
    end
  end
end