require_relative "../spec_helper"

describe "the login page" do
    it "will not let a user login without entering details" do
        visit "/login"
        click_button "Submit"
        expect(page).to have_content "Details incorrect, please try again"
    end

    it "will not let a user login without a username" do
        visit "/login"
        fill_in "password", with: "password123"
        click_button "Submit"
        expect(page).to have_content "Details incorrect, please try again"
    end

    it "will not let a user login without a password" do
        visit "/login"
        fill_in "username", with: "Joshua123"
        click_button "Submit"
        expect(page).to have_content "Details incorrect, please try again"
    end

    context "wrong username or password is entered" do
        it "will not let the user login" do
            visit "/login"
            fill_in "username", with: "Matthew"
            fill_in "password", with: "password"
            click_button "Submit"
            expect(page).to have_content "Details incorrect, please try again"
        end
    end

    context "correct username and password are entered" do
        it "will let the user login" do
            visit "/login"
            fill_in "username", with: "learner1"
            fill_in "password", with: "learner1"
            click_button "Submit"
            expect(page).to have_content "Courses Page"
        end
    end
end

        
