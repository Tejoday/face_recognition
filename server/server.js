const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');
const sqlite3 = require('sqlite3').verbose();
const path = require('path');

// Initialize express app
const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors());
app.use(bodyParser.json({ limit: '50mb' }));
app.use(bodyParser.urlencoded({ extended: true, limit: '50mb' }));

// Initialize database
const db = new sqlite3.Database(path.join(__dirname, 'face_recognition.db'));

// Create tables if they don't exist
db.serialize(() => {
  db.run(`
    CREATE TABLE IF NOT EXISTS users (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
    )
  `);
  
  db.run(`
    CREATE TABLE IF NOT EXISTS face_data (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL,
      face_vertices TEXT NOT NULL,
      FOREIGN KEY (user_id) REFERENCES users (id)
    )
  `);
});

// Face recognition function - compares face data with stored faces
function compareFaces(newFaceData, storedFaceData) {
  try {
    // Parse the stored face data
    const storedFace = JSON.parse(storedFaceData);
    
    // Simple comparison based on facial landmarks
    // In a real app, you would use a more sophisticated algorithm
    let matchScore = 0;
    let totalPoints = 0;
    
    // Compare landmarks if they exist
    if (newFaceData.landmarks && Object.keys(newFaceData.landmarks).length > 0) {
      for (const [key, point] of Object.entries(newFaceData.landmarks)) {
        if (storedFace.landmarks && storedFace.landmarks[key]) {
          const storedPoint = storedFace.landmarks[key];
          
          // Calculate distance between points
          const distance = Math.sqrt(
            Math.pow(point.x - storedPoint.x, 2) + 
            Math.pow(point.y - storedPoint.y, 2)
          );
          
          // If distance is small enough, consider it a match
          if (distance < 20) {
            matchScore++;
          }
          
          totalPoints++;
        }
      }
    }
    
    // Calculate match percentage
    const matchPercentage = totalPoints > 0 ? (matchScore / totalPoints) * 100 : 0;
    
    // Return true if match percentage is above threshold
    return matchPercentage > 70;
  } catch (error) {
    console.error('Error comparing faces:', error);
    return false;
  }
}

// API Routes
// Register a new user
app.post('/api/register', (req, res) => {
  const { name, faceData } = req.body;
  
  if (!name || !faceData) {
    return res.status(400).json({ error: 'Name and face data are required' });
  }
  
  db.run('INSERT INTO users (name) VALUES (?)', [name], function(err) {
    if (err) {
      console.error('Error inserting user:', err);
      return res.status(500).json({ error: 'Failed to register user' });
    }
    
    const userId = this.lastID;
    const faceDataString = JSON.stringify(faceData);
    
    db.run('INSERT INTO face_data (user_id, face_vertices) VALUES (?, ?)', 
      [userId, faceDataString], 
      (err) => {
        if (err) {
          console.error('Error inserting face data:', err);
          return res.status(500).json({ error: 'Failed to save face data' });
        }
        
        res.status(201).json({ 
          message: 'User registered successfully', 
          userId, 
          name 
        });
      }
    );
  });
});

// Login with face recognition
app.post('/api/login', (req, res) => {
  const { faceData } = req.body;
  
  if (!faceData) {
    return res.status(400).json({ error: 'Face data is required' });
  }
  
  // Get all face data from database
  db.all('SELECT u.id, u.name, f.face_vertices FROM users u JOIN face_data f ON u.id = f.user_id', [], (err, rows) => {
    if (err) {
      console.error('Error retrieving face data:', err);
      return res.status(500).json({ error: 'Failed to verify face' });
    }
    
    // Compare face data with each stored face
    for (const row of rows) {
      const isMatch = compareFaces(faceData, row.face_vertices);
      
      if (isMatch) {
        return res.status(200).json({ 
          message: 'Login successful', 
          userId: row.id, 
          name: row.name 
        });
      }
    }
    
    // No match found
    res.status(401).json({ error: 'Face not recognized' });
  });
});

// Get all users (for testing)
app.get('/api/users', (req, res) => {
  db.all('SELECT id, name FROM users', [], (err, rows) => {
    if (err) {
      console.error('Error retrieving users:', err);
      return res.status(500).json({ error: 'Failed to retrieve users' });
    }
    
    res.status(200).json(rows);
  });
});

// Start server
app.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
});