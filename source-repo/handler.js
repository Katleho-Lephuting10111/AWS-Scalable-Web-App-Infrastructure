// Lambda Handler for Express Backend
// Converts API Gateway events to Express and vice versa

import express from 'express';
import cors from 'cors';
import { v4 as uuidv4 } from 'uuid';
import {
  createUser,
  getUser,
  getAllUsers,
  getUsersByType,
  createSwipe,
  getSwipe,
  createMatch,
  getMatchesForUser
} from './db.js';

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors());
app.use(express.json());
app.use(express.static('public'));

// Health check endpoint
app.get('/api/health', (req, res) => {
  res.json({ status: 'OK' });
});

// Users endpoints
app.get('/api/users', async (req, res) => {
  try {
    const users = await getAllUsers();
    res.json(users);
  } catch (error) {
    console.error('Error fetching users:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

app.get('/api/users/:id', async (req, res) => {
  try {
    const user = await getUser(req.params.id);
    if (!user) return res.status(404).json({ error: 'User not found' });
    res.json(user);
  } catch (error) {
    console.error('Error fetching user:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

app.post('/api/users', async (req, res) => {
  try {
    const { name, type, location, experience, pitch, img } = req.body;

    if (!name || !type || !location || !experience || !pitch) {
      return res.status(400).json({ error: 'Missing required fields' });
    }
    if (!['farmer', 'investor'].includes(type)) {
      return res.status(400).json({ error: 'Invalid user type' });
    }

    const user = {
      id: uuidv4(),
      name,
      type,
      location,
      experience,
      pitch,
      img: img || 'https://via.placeholder.com/300x200?text=No+Image'
    };
    const newUser = await createUser(user);
    res.status(201).json(newUser);
  } catch (error) {
    console.error('Error creating user:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

app.get('/api/users/:id/potential-matches', async (req, res) => {
  try {
    const user = await getUser(req.params.id);
    if (!user) return res.status(404).json({ error: 'User not found' });

    const oppositeType = user.type === 'farmer' ? 'investor' : 'farmer';
    const potentialUsers = await getUsersByType(oppositeType);

    const filteredUsers = [];
    for (const potentialUser of potentialUsers) {
      if (potentialUser.id !== user.id) {
        const existingSwipe = await getSwipe(user.id, potentialUser.id);
        if (!existingSwipe) filteredUsers.push(potentialUser);
      }
    }

    res.json(filteredUsers);
  } catch (error) {
    console.error('Error fetching potential matches:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

app.post('/api/swipe', async (req, res) => {
  try {
    const { userId, targetUserId, action } = req.body;

    if (!userId || !targetUserId || !action) {
      return res.status(400).json({ error: 'Missing required fields' });
    }
    if (!['like', 'dislike'].includes(action)) {
      return res.status(400).json({ error: 'Invalid action' });
    }
    if (userId === targetUserId) {
      return res.status(400).json({ error: 'Cannot swipe on yourself' });
    }

    const user = await getUser(userId);
    const targetUser = await getUser(targetUserId);
    if (!user || !targetUser) return res.status(404).json({ error: 'User not found' });

    const existingSwipe = await getSwipe(userId, targetUserId);
    if (existingSwipe) return res.status(400).json({ error: 'Already swiped on this user' });

    await createSwipe({ userId, targetUserId, action });

    if (action === 'like') {
      const reciprocalSwipe = await getSwipe(targetUserId, userId);
      if (reciprocalSwipe && reciprocalSwipe.action === 'like') {
        await createMatch({
          user1Id: userId < targetUserId ? userId : targetUserId,
          user2Id: userId < targetUserId ? targetUserId : userId
        });
        return res.json({ matched: true });
      }
    }

    res.json({ matched: false });
  } catch (error) {
    console.error('Error processing swipe:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

app.get('/api/users/:id/matches', async (req, res) => {
  try {
    const matches = await getMatchesForUser(req.params.id);
    res.json(matches);
  } catch (error) {
    console.error('Error fetching matches:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
});

// Export handler for Lambda
export const handler = async (event) => {
  // Simple request logging
  console.log('Event:', JSON.stringify(event, null, 2));

  // Handle CORS preflight
  if (event.requestContext.http.method === 'OPTIONS') {
    return {
      statusCode: 200,
      headers: {
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Headers': 'Content-Type,X-Amz-Date,Authorization,X-Api-Key,X-Amz-Security-Token',
        'Access-Control-Allow-Methods': 'GET,POST,PUT,DELETE,OPTIONS'
      },
      body: ''
    };
  }

  try {
    // Parse the HTTP method, path, and query string from the event
    const method = event.requestContext.http.method;
    const path = event.requestContext.http.path;
    const queryStringParameters = event.queryStringParameters || {};

    // Create a mock request object
    const mockReq = {
      method,
      path,
      query: queryStringParameters,
      body: event.body ? JSON.parse(event.body) : {},
      params: event.pathParameters || {}
    };

    // Create a mock response object
    let statusCode = 200;
    const headers = {
      'Content-Type': 'application/json',
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Headers': 'Content-Type,X-Amz-Date,Authorization,X-Api-Key,X-Amz-Security-Token',
      'Access-Control-Allow-Methods': 'GET,POST,PUT,DELETE,OPTIONS'
    };
    let responseBody = {};

    // Mock res object
    const mockRes = {
      status: (code) => {
        statusCode = code;
        return mockRes;
      },
      json: (data) => {
        responseBody = data;
        return mockRes;
      },
      send: (data) => {
        responseBody = data;
        return mockRes;
      },
      setHeader: (name, value) => {
        headers[name] = value;
      }
    };

    // Find the matching route
    let found = false;
    
    // Health check
    if (method === 'GET' && path === '/api/health') {
      await app._router.handle(mockReq, mockRes);
      found = true;
    }
    // GET /api/users
    else if (method === 'GET' && path === '/api/users' && !mockReq.query.id) {
      await app._router.handle(mockReq, mockRes);
      found = true;
    }
    // GET /api/users/:id
    else if (method === 'GET' && path.match(/^\/api\/users\/[^/]+$/)) {
      const id = path.split('/').pop();
      mockReq.params.id = id;
      mockReq.path = '/api/users/:id';
      await app._router.handle(mockReq, mockRes);
      found = true;
    }
    // POST /api/users
    else if (method === 'POST' && path === '/api/users') {
      await app._router.handle(mockReq, mockRes);
      found = true;
    }
    // GET /api/users/:id/potential-matches
    else if (method === 'GET' && path.match(/^\/api\/users\/[^/]+\/potential-matches$/)) {
      const id = path.split('/')[3];
      mockReq.params.id = id;
      mockReq.path = '/api/users/:id/potential-matches';
      await app._router.handle(mockReq, mockRes);
      found = true;
    }
    // POST /api/swipe
    else if (method === 'POST' && path === '/api/swipe') {
      await app._router.handle(mockReq, mockRes);
      found = true;
    }
    // GET /api/users/:id/matches
    else if (method === 'GET' && path.match(/^\/api\/users\/[^/]+\/matches$/)) {
      const id = path.split('/')[3];
      mockReq.params.id = id;
      mockReq.path = '/api/users/:id/matches';
      await app._router.handle(mockReq, mockRes);
      found = true;
    }

    if (!found) {
      statusCode = 404;
      responseBody = { error: 'Not found' };
    }

    return {
      statusCode,
      headers,
      body: JSON.stringify(responseBody)
    };
  } catch (error) {
    console.error('Error handling request:', error);
    return {
      statusCode: 500,
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      },
      body: JSON.stringify({ error: 'Internal server error' })
    };
  }
};

