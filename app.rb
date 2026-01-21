require "require_all"
require "sinatra"
require "sinatra/flash"
require "sinatra/reloader"
require "sequel"
require "set"
require "json"


DB = Sequel.sqlite("db/Team26.db")

# App
require_rel "db", "controllers", "models"
enable :sessions


class User
    attr_accessor :userID
    attr_accessor :email
    attr_accessor :username
    attr_accessor :phoneNumber
    attr_accessor :degree
    attr_accessor :year
    attr_accessor :suspended
    attr_accessor :roles
    attr_accessor :providers
    
    def initialize(userID)
        userDetails = DB[:Users].first(UserID: userID)
        if userDetails.nil?
            raise "Invalid UserID: Cannot find user with UserID (" + userID.to_s + ")"
        end
        @userID = userID
        updateDetails
    end

    def updateDetails
        userID = @userID
        userDetails = DB[:Users].first(UserID: userID)
        @email = userDetails[:Email]
        @username = userDetails[:Username]
        @phoneNumber = userDetails[:PhoneNumber]
        @degree = userDetails[:Degree]
        @year = userDetails[:Year]
        @suspended = userDetails[:Suspended]
        roleDatasets = DB[:UserRoles].select(:Role).where(UserID: userID)
        @roles = roleDatasets.map {|dataset| dataset[:Role]}
        if @roles.include? "Provider"
            providerDatasets = DB[:Providers].select(:Provider).where(UserID: userID)
            @providers = providerDatasets.map {|dataset| dataset[:Provider]}
        else
            @providers = nil
        end
    end

    def getHighestRole
        roles = @roles
        rolePriority = ["Admin", "Manager", "Moderator", "Provider", "Learner"]
        rolePriority.each {|role| return role if roles.include? role}
        return nil
    end
end


get "/" do
    erb :home
end


get "/courses-page" do
    # Finds the current user's degree in order to recommend new courses.
    user = session[:current_user]
    @current_degree = user.degree
    # Finds user's email in case there is a private course for them.
    @current_email = user.email
    # Finds user'd ID to display their courses/
    @current_id = user.userID
    erb :CoursesPage
end


# Allows the user to enter their details and log into the site.
get "/login" do
    # Redirect to the courses page if the user is already logged in.
    if session[:current_user].nil?

        last_email = session.delete("last_email")
        if last_email.nil? then
            @response_class = "inactive"
            @response_text = "Nothing to see here"
        else
            @response_class = "failed-fg"
            @response_text = "Details incorrect, please try again"
            @last_email = last_email
        end
        erb :login
    else
        case session[:current_user].getHighestRole
        when "Admin"
          redirect "/adminPage"
        when "Manager"
          redirect "/managerPage"
        when "Moderator"
          redirect "/moderatorPage"
        when "Provider"
            redirect "/provider"
        else
          redirect "/courses-page"
        end
    end
end

post "/logout" do
    session.delete(:current_user)
    redirect "/"
end
# Verifies the information provided in the form from /login.
post "/login/process" do
    input_email = params["email"]
    input_password = params["password"]

    # Searches database for first user with matching details.
    match = DB[:Users].first(Email: input_email, Password: input_password)

    # If no match was found, refresh page for another attempt.
    if match.nil? then
        session[:last_email] = input_email
        redirect "/login"
    
    # If a match was found, save UserID and redirect.
    else
        userID = match[:UserID]
        currentUser = User.new(userID)
        session[:current_user] = currentUser
        roles = currentUser.roles
        suspended = currentUser.suspended

        if suspended == "true" then
            redirect "/theSuspendedPage"

        else
            case currentUser.getHighestRole
            when "Admin"
                redirect "/adminPage"
            when "Manager"
                redirect "/managerPage"
            when "Moderator"
                redirect "/moderatorPage"
            when "Provider"
                redirect "/provider"
            when "Learner"
                redirect "/courses-page"
            else
                redirect "/"
            end
        end
    end
end


get "/register" do
    # Redirect to the courses page if the user is already logged in.
    redirect "/courses-page" unless session[:current_user].nil?

    # Retrieve details used and error thrown in the last register attempt (if there was one).
    register_details = session.delete("register_details")
    register_error = session.delete("register_error")

    # If there was no error thrown, proceed as normal.
    if register_error.nil? then
        @response_class = "inactive"
        @response_text = "Nothing to see here"
        @step_1_class = "indicator-grey"
        @step_2_class = "indicator-grey"

    # If there was an error, declare it to the user.
    else
        @response_class = "failed-fg"
        @response_text = register_error

        # If an error has occured, it can be assumed that the required details were not filled in.
        @step_1_class = "indicator-red"

        # If none of the personal details were not filled out, mark that section as incomplete.
        if [register_details[:username], register_details[:forename],
            register_details[:surname], register_details[:phone_number]].all? {|item| item == ""} then
            @step_2_class = "indicator-red"
        
        # If at least 1 section of the personal details was filled, mark as complete.
        else
            @step_2_class = "indicator-green"
        end
    end

    # Re-enter form details from last attempt (if they exist).
    if !register_details.nil? then
        @last_email = register_details[:email]
        @last_username = register_details[:username]
        @last_forename = register_details[:forename]
        @last_surname = register_details[:surname]
        @last_phone_number = register_details[:phone_number]
    end

    erb :register
end


post "/register/process" do
    register_details = {email: params["email"],
                        username: params["username"],
                        password: params["password"],
                        forename: params["forename"],
                        surname: params["surname"],
                        phone_number: params["phone_number"],
                        }
    
    if register_details[:email] == "" then
        session[:register_error] = "Please enter an email address"

    elsif register_details[:password] == "" then
        session[:register_error] = "Please enter a password"

    else
        # Turns all empty strings into nils.
        register_details.each {|key, value| register_details[key] = nil if value == ""}

        # Gets the next available UserID. This enables the system to handle "holes" in the database.
        currentIDs = DB[:Users].select_map(:UserID).to_set  # All IDs currently being used.
        presumedIDs = (1..currentIDs.length + 1).to_set  # All IDs that *should* be in use +1.
        availableIDs = presumedIDs - currentIDs  # All IDs currently not being used.
        newID = availableIDs.min  # First available ID.

        password_plain = register_details[:password]
        aes = OpenSSL::Cipher.new('AES-128-CBC').encrypt
        iv = Sequel.blob(aes.random_iv)
        salt = Sequel.blob(OpenSSL::Random.random_bytes(16))
        aes.key = OpenSSL::PKCS5.pbkdf2_hmac_sha1(password_plain, salt, 20_000, 16)


        # Insert user details into database.
        DB[:Users].insert(UserID: newID,
                          Email: register_details[:email],
                          Username: register_details[:username],
                        #   first_name: register_details[:forename],
                        #   last_name: register_details[:surname],
                          PhoneNumber: register_details[:phone_number],
                        #   iv: iv,
                        #   salt: salt,
                        #   Password: Sequel.blob(aes.update(password_plain) + aes.final))
                          Password: password_plain)
        DB[:UserRoles].insert(UserID: newID, Role: "Learner")

        # Automatically log the user in using these details.
        session[:current_user] = User.new(newID)
        redirect "/courses-page"
    end

    # Remove the password from the details for security purposes.
    register_details.delete("password")

    session[:register_details] = register_details
    redirect "/register"
end


get "/edit-profile" do
    if session[:current_user].nil?
        erb :home
    else
        user = session[:current_user]
        @placeholder_username = user.username
        @placeholder_email = user.email
        @placeholder_phonenumber = user.phoneNumber
        @placeholder_degree = user.degree
        @placeholder_year = user.year
        @role = user.roles.inspect
        erb :edit_profile
    end 
end


# Allows the user to update their database
post "/edit-profile-process" do
    userID = session[:current_user].userID
    
    # Assigns variables for each of the form feilds
    new_username = params[:username]
    new_email = params[:email]
    p new_email
    new_phonenumber = params[:phonenumber]
    new_degree = params[:degree]
    new_year = params[:year]
    new_password = params[:password]

    # Updates the database if the form feilds aren't null
    DB[:Users].filter(UserID:userID).update(Username:new_username) unless new_username == ""
    DB[:Users].filter(UserID:userID).update(Email:new_email) unless new_email == ""
    DB[:Users].filter(UserID:userID).update(PhoneNumber:new_phonenumber) unless new_phonenumber == ""
    DB[:Users].filter(UserID:userID).update(Degree:new_degree) unless new_degree == ""
    DB[:Users].filter(UserID:userID).update(Year:new_year) unless new_year == ""
    DB[:Users].filter(UserID:userID).update(Password:new_password) unless new_password == ""

    # Update user object.
    session[:current_user].updateDetails
    
    # Redirects to the home page 
    erb :home
end
get "/roleStatus" do
    user = session[:current_user]
    roles = user.roles
    roleText = roles.join(", ")
    @role = roleText
    erb :roleStatus
end

get "/theSuspendedPage" do
    #deletes the session token so that if they were previosly logged in before getting suspended they wouldnt be taken straight to the courses page etc
    session.delete(:current_user)
    erb :theSuspendedPage
end

#this has validation to make sure that the email address has been entered and then it checks to see 
#if the user with that email is in the databasee and then if it passes these valdiation checks#then it sets the requestUnsuspend column
#to true for that user
post "/process-request-unsuspend" do
    email = params["email"]
    
    if email.nil? || email.empty?
        flash[:error] = "Email address is required"
        redirect "/unsuspend-account"
    end
    
    user = DB[:Users].first(Email: email)
    if user.nil?
        flash[:error] = "No user with that email address found"
        redirect "/theSuspendedPage"
    else
        DB[:Users].where(Email: email).update(requestUnsuspend: true)
        flash[:success] = "Your request to unsuspend your account has been received. We'll review your request and get back to you soon."
        redirect "/"
    end
end

#sends a list of users where they have requested a password change to the erb file
get "/update_details_form" do
    @requested = DB[:Users].filter(hasRequestedPasswordChange: true)
    erb :update_details_form
  end

#takes the details entered by the admin and uses it to update the database with a new password for the user
post "/process-change-password-form" do
    email = params["email"]
    new_Password = params["new_Password"]

    form_was_submitted = !email.nil? || !new_Password.nil?

    @submission_error = nil
    @username_error = nil
    @new_Password_error = nil

    if form_was_submitted
        # sanitise the values by removing whitespace
        email.strip!
        new_Password.strip!

        # now proceed to validation        
        @username_error = "Please enter a value for Username" if email.empty?
        @new_Password_error = "Please enter a value for password" if new_Password.empty?
        @submission_error = "Please correct the errors below" unless @username_error.nil? && @new_Password_error.nil?
        DB2 = Sequel.sqlite("db/Team26.db")
        match = DB[:Users].first(Email: email)

        if match.nil?
            @userExistError = "Username Doesnt exist"
            @submission_error = "Please correct the errors below" unless @username_error.nil? && @new_Password_error.nil?
            erb :update_details_form
        else
            DB[:Users].filter(Email:email).update(hasRequestedPasswordChange:false)
            DB[:Users].filter(Email:email).update(Password:new_Password)

            # will go to back to admin dashboard
            erb :adminPage
        end
    end
end

#sends a list of users where they have requested an email change to the erb file
get "/updateEmailForm" do
    @requested = DB[:Users].filter(hasRequestedEmailChange: true)
    erb :updateEmailForm
end

#takes info from the forms and it checks it to see if it is valid and then updates the database with the new email
post "/process-change-email-form" do
    old_email = params["old_email"]
    new_email = params["new_email"]

    form_was_submitted = !old_email.nil? || !new_email.nil?

    @submission_error = nil
    @username_error = nil
    @new_email_error = nil

    if form_was_submitted
        # sanitise the values by removing whitespace
        old_email.strip!
        new_email.strip!

        # now proceed to validation        
        @username_error = "Please enter a value for Username" if old_email.empty?
        @new_email_error = "Please enter a value for email" if new_email.empty?
        @submission_error = "Please correct the errors below" unless @username_error.nil? && @new_email_error.nil?
        DB2 = Sequel.sqlite("db/Team26.db")
        match = DB[:Users].first(Email: old_email)

        if match.nil?
            @userExistError = "Username Doesnt exist"
            @submission_error = "Please correct the errors below" unless @username_error.nil? && @new_email_error.nil?
            erb :updateEmailForm
        else
            DB[:Users].filter(Email:old_email).update(hasRequestedEmailChange:false)
            DB[:Users].filter(Email:old_email).update(Email:new_email)

            # will go to back to admin dashboard.
            erb :adminPage
        end
    end
end

#gives the erb file lists of suspended users/ones that have requested an email change and password change
get "/adminPage" do
    @usersSuspended = DB[:Users].filter(Suspended: "true")
    @coursesEmail = DB[:Users].filter(hasRequestedEmailChange: true)
    @coursesPassword = DB[:Users].filter(hasRequestedPasswordChange: true)
    erb :adminPage
end


get "/SuspendedPage" do
    erb :SuspendedPage
end

#does validation checks and then updates the database for the user that is to be suspended
post "/process-suspend-form" do

    @submission_error = nil
    suspend = "true"

    email = params["email"]
    match = DB[:Users].first(Email: email)

    if match.nil?
        @emailExistError = "Email Doesnt exist"
        @submission_error = "Please correct the errors below" unless email.nil?
        erb :SuspendedPage
    else
        DB[:Users].filter(Email:email).update(Suspended:suspend)
        # will go to back to admin dashboard.
        erb :adminPage
    end
end


get "/UnsuspendPage" do
    @users = DB[:Users].filter(Suspended: "true")
    erb :UnsuspendPage
end


post "/process-unsuspend-form" do

    @submission_error = nil
    suspend = nil

    email = params["email"]
    match = DB[:Users].first(Email: email)

    if match.nil?
        @emailExistError = "Email Doesnt exist"
        @submission_error = "Please correct the errors below" unless email.nil?
        erb :UnsuspendPage
    else
        DB[:Users].filter(Email:email).update(Suspended:suspend)
        DB[:Users].filter(Email:email).update(requestUnsuspend:false)
        # will go to back to admin dashboard.
        erb :adminPage
    end
end


get "/managerPage" do
    @courses = DB[:Courses].all
    erb :managerPage
end

get "/moderatorPage" do
    @updated = DB[:UpdatedCourses].all
  erb :moderatorPage
end

get "/moderatorPage" do
    @recommended = DB[:RecommendedCourses].all
  erb :moderatorPage
end

post "/process-add-new-course" do
    # Get the details of the course
    course_details = {name: params["name"],
                      subject: params["subject"],
                      link: params["link"],
                      private: params["private"],
                      description: params["description"]
                      }
  
    if course_details[:name] == "" then
        session[:course_error] = "Please enter a course name"

    elsif course_details[:subject] == "" then
        session[:course_error] = "Please enter a subject"
  
    elsif course_details[:link] == "" then
        session[:course_error] = "Please enter a link to the course"

    else
        # If the private box was empty it will set private to "no".
        if course_details[:private] == "" then
            course_details[:private] = "no"
        end

        # Gets the next available CourseID. This enables the system to handle "holes" in the database.
        currentIDs = DB[:Courses].select_map(:CourseID).to_set  # All IDs currently being used.
        presumedIDs = (1..currentIDs.length + 1).to_set  # All IDs that *should* be in use +1.
        availableIDs = presumedIDs - currentIDs  # All IDs currently not being used.
        newID = availableIDs.min  # First available ID.

        # Insert course details into database.
        DB[:Courses].insert(CourseID: newID,
                            Name: course_details[:name],
                            Subject: course_details[:subject],
                            Link: course_details[:link],
                            Private: course_details[:private],
                            Description: course_details[:description])
    end

    redirect "/moderatorPage"
end

# Defines a route for handling requests to the "/course-details" URL path
get "/course-details" do
    
    # Retrieves a course record from the database, using the value of the "id" parameter from the request URL
    @courseDetails = Courses.find(CourseID: params[:id])
    erb :course_details_page
end



post "/process-update-course-details" do
    # Gets new course details
    course_update_details = {
                        id: params["courseID"],
                        name: params["name"],
                        subject: params["subject"],
                        link: params["link"],
                        private: params["private"],
                        description:params["description"]
                        }
    
    if course_update_details[:name] == "" then
        session[:course_error] = "Please enter a course name"
  
    elsif course_update_details[:subject] == "" then
        session[:course_error] = "Please enter a subject"
    
    elsif course_update_details[:link] == "" then
        session[:course_error] = "Please enter a link to the course"
  
    else
      # If the private box was empty it will set private to "no".
      if course_update_details[:private] == "" then
        course_update_details[:private] = "no"
      end

      # Updates the course in the database.
      course = DB[:Courses].where(CourseID: course_update_details[:id])
      course.update(
        Name: course_update_details[:name],
        Subject: course_update_details[:subject],
        Link: course_update_details[:link],
        Private: course_update_details[:private],
        Description: course_update_details[:description]
      )
    end
  
    redirect "/moderatorPage"
  end

get "/suggestCourse" do
    erb :suggestCourse
end

get "/rateCourse" do
    @courses = DB[:Courses].all
    erb :rateCourse
end

#takes parameters from erb file and it takes the old values from database combines with the new ones
#to get new average ratings/total ratings/number of ratings
#updates the database with these new values

post "/rateCourse" do
    course_name = params[:course_name]
    rating_value = params[:rating].to_i

    #getting number of ratings and incrementing by 1
    number_of_ratings = DB[:Courses].select(:numberOfRatings).where(Name: course_name).first[:numberOfRatings]
    new_number_of_ratings = number_of_ratings + 1 

    #getting the total rating and adding it to new rating 
    total_rating = DB[:Courses].select(:totalRating).where(Name: course_name).first[:totalRating]
    new_total_rating = total_rating.to_f + rating_value

    #making new average rating
    new_average_rating = new_total_rating.to_f / new_number_of_ratings
    new_average_rating = new_average_rating.round(2)

    #updating database courses table with all new values
    DB[:Courses].where(Name: course_name).update(numberOfRatings: new_number_of_ratings, totalRating: new_total_rating, 
        averageRating: new_average_rating)
    redirect "/courses-page"
end
  

post "/process-suggest-new-course" do
    # Get the details of the suggested course
    course_details = {name: params["name"],
                        subject: params["subject"],
                        link: params["link"],
                        }
    
    if course_details[:name] == "" then
        session[:course_error] = "Please enter a course name"
  
    elsif course_details[:subject] == "" then
        session[:course_error] = "Please enter a subject"
    
    elsif course_details[:link] == "" then
        session[:course_error] = "Please enter a link to the course"
  
    else

    # Gets the next available CourseID. This enables the system to handle "holes" in the database.
    currentIDs = DB[:RecommendedCourses].select_map(:CourseID).to_set  # All IDs currently being used.
    presumedIDs = (1..currentIDs.length + 1).to_set  # All IDs that *should* be in use +1.
    availableIDs = presumedIDs - currentIDs  # All IDs currently not being used.
    newID = availableIDs.min  # First available ID.
  
    # Insert course details into database.
    DB[:RecommendedCourses].insert(CourseID: newID,
                      Name: course_details[:name],
                      Subject: course_details[:subject],
                      Link: course_details[:link])
    end
  
    redirect "/courses-page"
end

get "/requestNewPasswordOrEmail" do
    erb :requestNewPasswordOrEmail
end

#uses parameters to update database with requested password and the fact that this user has 
#requested a password change
post "/reset_password" do
    email = params["email"]
    new_password = params["password"]
    match = DB[:Users].first(Email: email)
  
    if match.nil?
      flash[:password_error] = "Email does not exist"
      redirect back
    else
      DB[:Users].filter(Email: email).update(requestedPassword: new_password)
      DB[:Users].filter(Email: email).update(hasRequestedPasswordChange: true)
      flash[:success] = "Password successfully updated"
      redirect "/"
    end
end

post "/reset_email" do
    currentEmail = params["current_email"]
    newEmail = params["new_email"]
    match = DB[:Users].first(Email: currentEmail)
  
    if match.nil?
      flash[:email_error] = "Email does not exist"
      redirect back
    else
      DB[:Users].filter(Email: currentEmail).update(requestedEmail: newEmail)
      DB[:Users].filter(Email: currentEmail).update(hasRequestedEmailChange: true)

      flash[:success] = "Email successfully updated"
      redirect "/"
    end
end


get "/provider" do
    # Redirect user to login page if not already logged in.
    redirect "/login" if session[:current_user].nil?

    @output = ""  # Houses the main HTML for the page.
    headers = ["Name", "Subject", "Description", "Link", "Private"]
    headerText = ""
    headers.each {|header| headerText += "<th>#{header}</th>"}

    # Build a table for each provider assigned to the user.
    user = session[:current_user]
    user.providers.each do |provider|
        tableText = "<h1>Courses available for Course Provider \"#{provider}\"</h1><table>#{headerText}"
        # In current table, add all courses linked to current provider.
        providerCourses = DB[:Courses].where(Provider: provider)
        providerCourses.each do |course|
            rowText = ""
            values = [course[:Name], course[:Subject], course[:Description], course[:Link], course[:Private]]
            values.each {|value| rowText += "<td>#{value}</td>"}
            # Build table row HTML using course details.
            rowText += "<td><form method='post' action='/edit-provider-course'><input type='hidden' name='CourseID'
                value='#{course[:CourseID]}'><input type='submit' value='Edit Course'></form></td>"
            tableText += "<tr>#{rowText}</tr>"
        end
        tableText += "</table>"
        @output += tableText
    end
    erb :providerMain
end

post "/edit-provider-course" do
    course = DB[:Courses].first(CourseID: params[:CourseID])
    @courseID = params[:CourseID]
    @courseName = course[:Name]
    @courseSubject = course[:Subject]
    @courseDescription = course[:Description]
    @courseLink = course[:Link]
    @coursePrivate = '<input type="checkbox" name="CoursePrivate"'
    if course[:Private] != "no"
        @coursePrivate += " checked"
    end
    @coursePrivate += ">"
    erb :providerEdit
end

post "/update-provider-course" do
    if params[:CoursePrivate] == "on"
        coursePrivate = "yes"
    else
        coursePrivate = "no"
    end
    course = DB[:Courses].where(CourseID: params[:CourseID])
    course.update(Name: params[:CourseName],
                  Subject: params[:CourseSubject],
                  Description: params[:CourseDescription],
                  Link: params[:CourseLink],
                  Private: coursePrivate)

    redirect "/provider"
end



get "/testing" do
    DB[:Users].all.each do |user|
        p user[:UserID]
    end
end

#gets the column courses clicked for all the courses and then creates a list of the courses in the order of these clicks
#same for rating but in descending order so that the highests rated course is at the beginning of the list
get "/reports" do
    @courses = DB[:Courses].order(Sequel.desc(:CourseClicked))
    @coursesRating = DB[:Courses].order(Sequel.desc(:averageRating))
    erb :reports
end





post "/update-courses-clicked" do
    request.body.rewind
    data = JSON.parse(request.body.read)

  
    if DB[:Courses].where(Link: data['link'], CourseClicked: nil).count > 0
        # If it's NULL, set it to 1
        DB[:Courses].where(Link: data['link']).update(CourseClicked: 1)
    else
        # If it's not NULL, increment it by 1
        a = DB[:Courses].select(:CourseClicked).where(Link: data['link']).first[:CourseClicked]
        a = a+1
        DB[:Courses].where(Link: data['link']).update(CourseClicked: a)    
    end
  
    # Return a success response
    { success: true }.to_json
end



post "/user-adds-course" do
    # Get the ID of the User and Course clicked on
    courseID = params["courseID"]
    userID = session[:current_user].userID

    # Add both to the Enrollment table
    DB[:Enrollment].insert(UserID: userID, CourseID: courseID)

    redirect "/courses-page"
end

get "/requestRole" do
    erb :requestRole
end

post "/process-request-new-role" do
    # Get the details of the suggested course
    request_details = {email: params["email"],
                        role: params["role"],
                        }
    
    if request_details[:email] == "" then
        session[:request_error] = "Please enter an email"
  
    elsif request_details[:role] == "" then
        session[:request_error] = "Please enter a role"

    else

    # Adds requested role to database.
    DB[:Users].filter(Email: request_details[:email]).update(requestedRole: request_details[:role])
  
    erb :edit_profile 
    end
end

post "/process-add-role" do
    # Gets the user's ID and the role they are changing to.
    userID = params["id"] 
    role = params["role"]

    # Add values to the UserRoles table.
    DB[:UserRoles].insert(UserID: userID, Role: role)
    erb :adminPage
end
