require 'spec_helper'

describe "Home page" do
  before { visit '/' }
  
  # Test to check if the title of the page is correct
  it "has a title" do
    expect(page).to have_title("HomePage")
  end
  
  # Test to check if the 'CHOOSE' header is present
  it "has a 'CHOOSE' header" do
    expect(page).to have_css("h1", text: "CHOOSE")
  end
  
  # Test to check if the 'YOUR FUTURE WITH EDFLIX' subheader is present
  it "has a 'YOUR FUTURE WITH EDFLIX' subheader" do
    expect(page).to have_css("h4", text: "YOUR FUTURE WITH EDFLIX")
  end
  
  # Test to check if the paragraph describing the service is present
  it "has a paragraph describing the service" do
    expect(page).to have_css("h2", text: "We provide a smooth, easy interface to access a wide range of the best online courses to help you learn easier. To get started just click Register Now")
  end
  
  # Test to check if there are no error alerts present on the page
  it "does not have any errors" do
    expect(page).not_to have_css("div.alert.alert-danger")
  end
  
  # Test to check if clicking the 'Register Now' button takes the user to the correct path
  it "allows the user to click the 'Register Now' button" do
    click_link "Register Now"
    expect(page).to have_current_path("/register")
  end
  
  # Test to check if clicking the 'Login' button takes the user to the correct path
  it "allows the user to click the 'Login' button" do
    click_link "Login"
    expect(page).to have_current_path("/login")
  end

  

 
  
    
  
end
