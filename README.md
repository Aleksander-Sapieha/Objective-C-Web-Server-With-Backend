# Objective-C Web Server With Backend

This project is an example of a web server written in Objective-C with a backend that interacts with a SQLite database. It demonstrates how to set up a simple web server, handle HTTP requests, and manage user data.

## Features
- Simple web server in Objective-C
- Backend integration with SQLite database
- User management (add and list users)
- Handles HTTP requests and responses
- Serves static files from the `www` directory
- Built using Objective-C and SQLite

## Usage

1. Clone the repository:
   ```bash
   git clone https://github.com/yourusername/MVDB.git
   cd MVDB
   ```
2. Run the build and start script:
   ```bash
   ./run.py
   ```
3. Open your web browser and navigate to `http://localhost:8080` to access the web server.

## Adding Users

You can add users to the database using the backend's `addUser` method. For example, in your Objective-C code:
```objc
[Database addUser:"username" password:"password"];
```

## Listing Users

To list all users, use the `printUsers` method:
```objc
[Database printUsers];
```

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.