require "spec_helper"
require "sequel"


DB = Sequel.sqlite("./db/Team26.db")
testUserID = 6
userDetails = DB[:Users].first(UserID: testUserID)
email = userDetails[:Email]
password = userDetails[:Password]
providersList = DB[:Providers].where(UserID: testUserID).all

describe "Provider Page" do
    before(:all) do
        visit "/login"
        fill_in "email", with: email
        fill_in "password", with: password
        click_button "Login"
        visit "/provider"
    end

    it "displays the correct number of tables" do
        expect(page).to have_css("table", :count => providersList.length)
    end

    it "displays the correct number of records in a table" do
        firstProvider = providersList[0][:Provider]
        matchingCourses = DB[:Courses].where(Provider: firstProvider).all
        expect(page).to have_css("tr", :count => matchingCourses.length)
    end
end
