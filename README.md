# PawTrack 

## Final Project – iOS Development Course

PawTrack is an iOS mobile application that allows dog owners to manage and track their dogs' daily activities in a simple and organized way.
The application helps users maintain information about their dogs, record daily activities, review activity history, and monitor their pets through an intuitive mobile interface built with UIKit and Firebase services.


## Features

### User Authentication

* User registration with email and password
* Secure login and logout
* Persistent user sessions
* Account deletion with complete user data removal

### Dog Management

* Add multiple dog profiles
* Edit dog information
* Store dog details including:

  * Name
  * Age
  * Weight
  * Notes
* Add and update dog profile images

### Activity Tracking

Users can record different types of activities for each dog:

* Walk
* Food
* Water
* Medicine
* Vet Visit
* Grooming
* Play
* Sleep
* Training

Each activity includes:

* Activity type
* Date and time
* Optional notes

### Activity History

* View all recorded activities
* Search activities
* Filter activities by dog
* Filter activities by activity type
* Delete activities when needed

### Daily Tracking

* Displays the number of activities completed today for each dog
* Updates automatically when activities are added or removed

### Appearance Settings

* Light Mode support
* Dark Mode support
* Theme preference persistence across app launches

### Account Management

* Logout functionality
* Secure account deletion
* Removal of:

  * Firebase Authentication account
  * Firestore user data
  * Realtime Database user data
  * Local dog images


## Technologies Used

### Frontend

* Swift
* UIKit
* Auto Layout
* MVC Architecture

### Backend & Cloud Services

* Firebase Authentication
* Cloud Firestore
* Firebase Realtime Database

### Local Storage

* UserDefaults
* Local File Storage for dog images



