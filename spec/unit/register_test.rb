require 'spec_helper'

# describe the "Register page" feature
describe "Register page" do
  # visit the '/register' page before each test
  before { visit '/register' }

  # test that the correct page title is displayed
  it "displays the correct page title" do
    expect(page).to have_title("Register")
  end

  # test that the registration form is displayed with all required fields
  it "displays the registration form with all required fields" do
    expect(page).to have_selector("form.details-form")
    expect(page).to have_selector("input[type='email'][name='email']")
    expect(page).to have_selector("input[type='password'][name='password']")
    expect(page).to have_selector("button", text: "Register")
  end

  # test that the optional fields are displayed
  it "displays optional fields" do
    expect(page).to have_selector("input[type='text'][name='username']")
    expect(page).to have_selector("input[type='text'][name='forename']")
    expect(page).to have_selector("input[type='text'][name='surname']")
    expect(page).to have_selector("input[type='text'][name='phone_number']")
  end

  # test that the correct registration steps are displayed
  it "displays correct registration steps" do
    expect(page).to have_selector("#register-steps p:nth-child(1)", text: "1Email and Password")
    expect(page).to have_selector("#register-steps p:nth-child(2)", text: "2Personal Details")
  end

  # test that the registration form can be submitted with valid input
  it "submits the registration form with valid input" do
    fill_in "email", with: "test@example.com"
    fill_in "password", with: "password"
    click_button "Register"
    expect(page).to have_selector("p.success", text: "Registration successful")
  end

  # test that an error message is displayed when invalid input is submitted
  it "displays error message if invalid input is submitted" do
    fill_in "email", with: "invalid_email"
    fill_in "password", with: "password"
    click_button "Register"
    expect(page).to have_selector("p.error", text: "Invalid email")
  end
end
