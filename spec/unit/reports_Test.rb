require 'spec_helper'

describe 'Reports page' do
  include Rack::Test::Methods

  def app
    Sinatra::Application
  end

  before do
    @courses = []
    @coursesRating = []
    @usersOnCourse = []
  end

  describe 'GET /reports' do
    it 'renders the reports page' do
      get '/reports'
      expect(last_response).to be_ok
      expect(last_response.body).to include('Reports')
    end

  end
end
