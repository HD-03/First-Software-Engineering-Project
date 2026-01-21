require_relative "../spec_helper"

describe "the register page" do
    it "will not add a user without a username and password" do
        visit "/register"
        click_button "Submit"
        expect(page).to have_content "Please input a "
    end

    it "will not add a user without a username" do
        visit "/register"
        fill_in "username", with: "Joshua123"
        click_button "Submit"
        expect(page).to have_content "Please input a password"
    end

    it "will not add a user without a username" do
        visit "/register"
        fill_in "password", with: "password123"
        click_button "Submit"
        expect(page).to have_content "Please input a username"
    end

    it "will register a user with a username and password" do
        visit "/register"
        fill_in "username", with: "Joshua123"
        fill_in "password", with: "password123"
        click_button "Submit"
        expect(page).to have_content "Successfully registered"
    end
end

