class User < Sequel::Model
  set_dataset DB[:users]
  plugin :validation_helpers

#   # validating user input [.valid?] method using validation_helpers plugin
#   def validate
#     super
#     validates_presence [:first_name, :surname, :username, :email, :password], message: "cannot be empty"
#     validates_unique :username, :email, message: 'is already taken'
#   end

  # signup method which store new user with AES encryption for password using salt & iv (initialization vector)
  def register(params)
    self.username = params.fetch("username", "").strip
    self.email = params.fetch("email", "").strip
    self.first_name = params.fetch("first_name", "").strip
    self.last_name = params.fetch("last_name", "").strip
    self.account_type = 1
    
    password_plain = params.fetch("password", "").strip
    if !password_plain.empty?
      # AES encryption take place
      begin
        aes = OpenSSL::Cipher.new('AES-128-CBC').encrypt
        self.iv = Sequel.blob(aes.random_iv)
        self.salt = Sequel.blob(OpenSSL::Random.random_bytes(16))
        aes.key = OpenSSL::PKCS5.pbkdf2_hmac_sha1(password_plain, salt, 20_000, 16)
        self.password = Sequel.blob(aes.update(password_plain) + aes.final)
      end
    end
  end
  
  # authenticate user attempt during login
  def authenticate(password_attempt)
    encrypted_password_attempt = encrypt_password_attempt(password_attempt)
    !encrypted_password_attempt.nil? && encrypted_password_attempt == password
  end  
  
  # encrypt the entered password attempt when login
  def encrypt_password_attempt(password_attempt)
    return nil if iv.nil? || salt.nil?
  
    begin
      aes = OpenSSL::Cipher.new('AES-128-CBC').encrypt
      aes.iv = iv
      aes.key = OpenSSL::PKCS5.pbkdf2_hmac_sha1(password_attempt, salt, 20_000, 16)
      encrypted_password_attempt = Sequel.blob(aes.update(password_attempt) + aes.final)
      encrypted_password_attempt
    rescue => e
      nil
    end
  
    encrypted_password_attempt
  end
  
  # load user data 
  def self.load_user(username)
    user_data = DB[:users].where(username: username).first
    return nil if user_data.nil?
  
    user = User.new
    user.user_id = user_data[:user_id]
    user.username = user_data[:username]
    user.email = user_data[:email]
    user.first_name = user_data[:first_name]
    user.last_name = user_data[:surname]
    user.password = user_data[:password]
    user.iv = user_data[:iv]
    user.salt = user_data[:salt]
   
  
    user
  end
end