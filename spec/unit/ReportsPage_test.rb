require 'spec_helper'

describe "Reports page" do
  before { visit '/reports' }
    it "has the correct column headings on the  course report" do
        expect(page).to have_css('thead tr th', text: 'Course ID')
        expect(page).to have_css('thead tr th', text: 'Course Name')
        expect(page).to have_css('thead tr th', text: 'Course Link')
        expect(page).to have_css('thead tr th', text: 'Course Subject')
        expect(page).to have_css('thead tr th', text: 'Course Clicks')
        expect(page).to have_css('thead tr th', text: 'Users')
    end
    it "has the correct column headings on the  user report" do
        expect(page).to have_css('thead tr th', text: 'Username')
        expect(page).to have_css('thead tr th', text: 'Email')
        expect(page).to have_css('thead tr th', text: 'Year')
        expect(page).to have_css('thead tr th', text: 'Degree')

    end 
    it "has the correct column lengths for the report tables"
        expect(page).to have_css('tr', count: @courses.count)
        expect(page).to have_css('tr', count: @users.count)
    end
    if @coursesRating.count == 0 
        expect(page).to have_css('p', text: 'The database is empty!')
    end

end
