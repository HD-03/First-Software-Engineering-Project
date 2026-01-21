# This code defines a Courses model class that inherits from the Sequel::Model class
class Courses < Sequel::Model

  # This line sets the dataset used by the Courses model to the "Courses" table in the database
  set_dataset DB[:Courses]

end
