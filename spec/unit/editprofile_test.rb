require 'spec_helper'

RSpec.describe "edit-profile.erb" do
  describe "GET /edit-profile" do
    before { get "/edit-profile" }

    it "responds with 200 status code" do
      expect(last_response.status).to eq(200)
    end

    it "displays the profile picture placeholder image" do
      expect(last_response.body).to include("<img src=\"./images/profilePicturePlaceholder.png\"")
    end

  end

  describe "POST /edit-profile/process" do
    before do
      post "/edit-profile/process", params = {
        username: "test_user",
        email: "test_email@example.com",
        phonenumber: "123-456-7890",
        degree: "test_degree",
        year: "2023"
      }
    end

    
    it "updates the user's profile details" do
      # Add code to check that the user's details have been updated in the database
    end
  end
end
