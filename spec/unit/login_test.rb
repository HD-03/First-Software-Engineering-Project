require 'spec_helper'

describe "Login page" do
  before { visit '/login' }

  it "displays the correct page title" do
    expect(page).to have_title("Login")
  end

  #it "displays the correct logo image" do

  it "displays the correct email image" do
    expect(page).to have_css("img.thick[src='./images/email.jpg'][alt='Placeholder Email']")
  end

  it "displays the correct key image" do
    expect(page).to have_css("img.thick[src='./images/keyPlaceholderTiny.PNG'][alt='Placeholder Key']")
  end

  #it "displays the email input field with the last entered email if available" do
  #expect(page).to have_css("input[type='email'][name='email'][placeholder='EMAIL'][value='<%=@last_email%>']")
  #end

  it "displays the password input field with the correct placeholder text" do
    expect(page).to have_css("input[type='password'][name='password'][placeholder='PASSWORD']")
  end

  it "displays the correct checkbox labels" do
    expect(page).to have_css("input[type='checkbox'][id='checkbox_1']+label[for='checkbox_1']", text: "G")
    expect(page).to have_css("input[type='checkbox'][id='checkbox_2']+label[for='checkbox_2']", text: "Y")
    expect(page).to have_css("input[type='checkbox'][id='checkbox_3']+label[for='checkbox_3']", text: "A")
    expect(page).to have_css("input[type='checkbox'][id='checkbox_4']+label[for='checkbox_4']", text: "F")
  end

  #it "displays the correct response message container class" do


  it "displays the correct hyperlink to reset password or email" do
    expect(page).to have_css("p.hyperlink a[href='./requestNewPasswordOrEmail']", text: "Forgot your Email or Password?")
  end

  #it "submits the login form with valid input" do


  #it "displays error message if invalid input is submitted" do

end
