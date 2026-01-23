// Global state
let profiles = [];
let currentIndex = 0;
let currentUserId = null; // Will be set dynamically based on login
let currentUser = null;

// API Base URL - Replace with your API Gateway URL after deployment
// Default uses local development server, or fallback to Terraform output
const API_BASE_URL = (
  window.API_BASE_URL ||
  "https://localhost:3000" ||
  "https://your-api-id.execute-api.region.amazonaws.com/production"
);

// Show loading state
function showLoading(elementId) {
  const element = document.getElementById(elementId);
  if (element) {
    element.innerHTML = '<div class="loading">Loading...</div>';
  }
}

// Show error state
function showError(elementId, message) {
  const element = document.getElementById(elementId);
  if (element) {
    element.innerHTML = `<div class="error">${message}</div>`;
  }
}

// Fetch all users from API
async function fetchUsers() {
  try {
    showLoading("profile-card");
    const response = await fetch(`${API_BASE_URL}/api/users`);
    
    if (!response.ok) {
      throw new Error(`HTTP error! status: ${response.status}`);
    }
    
    const data = await response.json();
    return data;
  } catch (error) {
    console.error("Error fetching users:", error);
    // Fallback to mock data if API is unavailable
    return fetchMockUsers();
  }
}

// Fetch potential matches for a user
async function fetchPotentialMatches(userId) {
  try {
    const response = await fetch(`${API_BASE_URL}/api/users/${userId}/potential-matches`);
    
    if (!response.ok) {
      throw new Error(`HTTP error! status: ${response.status}`);
    }
    
    const data = await response.json();
    return data;
  } catch (error) {
    console.error("Error fetching matches:", error);
    return [];
  }
}

// Fetch user's matches
async function fetchUserMatches(userId) {
  try {
    const response = await fetch(`${API_BASE_URL}/api/users/${userId}/matches`);
    
    if (!response.ok) {
      throw new Error(`HTTP error! status: ${response.status}`);
    }
    
    const data = await response.json();
    return data;
  } catch (error) {
    console.error("Error fetching user matches:", error);
    return [];
  }
}

// Record a swipe action
async function recordSwipe(swiperId, swipedId, direction) {
  try {
    // Convert direction to backend action format ('like' or 'dislike')
    const action = direction === "right" ? "like" : "dislike";
    
    const response = await fetch(`${API_BASE_URL}/api/swipe`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json"
      },
      body: JSON.stringify({
        userId: swiperId,
        targetUserId: swipedId,
        action: action,
        timestamp: new Date().toISOString()
      })
    });
    
    if (!response.ok) {
      throw new Error(`HTTP error! status: ${response.status}`);
    }
    
    const data = await response.json();
    // Convert backend response to match frontend expectation
    return { 
      isMatch: data.matched || false,
      matched: data.matched || false 
    };
  } catch (error) {
    console.error("Error recording swipe:", error);
    return null;
  }
}

// Mock data fallback when API is unavailable
const mockFarmerProfiles = [
  {
    id: "farmer-1",
    name: "Lerato Ramaphosa, 32",
    location: "South Africa, Limpopo",
    experience: "18 years in maize, pepper, and red bean farming",
    pitch: "Seeking a R250,000 cash injection to acquire additional land in exchange for a 7.8% equity stake.",
    img: "./Farmer Lerato.png",
    type: "farmer"
  },
  {
    id: "farmer-2",
    name: "Muziwakhe Matlala, 37",
    location: "Zambia, Lusaka",
    experience: "20 years in poultry production",
    pitch: "Seeking R1.2 million in funding to upgrade production facilities in exchange for a 25% equity stake.",
    img: "./Farmer Muzi.png",
    type: "farmer"
  },
  {
    id: "farmer-3",
    name: "Puleng Manaka, 24",
    location: "Lesotho, Maseru",
    experience: "6 years in cabbage, carrot, and onion farming",
    pitch: "Seeking R500,000 in capital to expand operations into South Africa in exchange for a 28% equity stake.",
    img: "./Farmer Puleng.jpg",
    type: "farmer"
  }
];

const mockInvestorProfiles = [
  {
    id: "investor-1",
    name: "Katleho Lephuting, 27",
    location: "South Africa, Gauteng",
    experience: "9 years in investment banking",
    lookingFor: "Small-scale beef farmers interested in transitioning to commercial operations.",
    img: "./Investor Kat.png",
    type: "investor"
  },
  {
    id: "investor-2",
    name: "Iman Oguwe, 29",
    location: "Namibia, Windhoek",
    experience: "7 years in accounting information systems",
    lookingFor: "Women-led poultry and piggery businesses aiming to scale operations across Africa.",
    img: "./Investor Iman.jpg",
    type: "investor"
  },
  {
    id: "investor-3",
    name: "Tony Steenkamp, 51",
    location: "South Africa, Western Cape",
    experience: "24 years in private equity and real estate",
    lookingFor: "Sustainable farms seeking access to Asian markets.",
    img: "./Investor Tony.jpg",
    type: "investor"
  }
];

// Fallback function when API is unavailable
function fetchMockUsers() {
  console.log("Using mock data (API unavailable)");
  return {
    farmers: mockFarmerProfiles,
    investors: mockInvestorProfiles
  };
}

// Home button functionality - navigate to login page
document.querySelector('nav a[href="#home"]').addEventListener("click", (e) => {
  e.preventDefault();
  // Hide the app section and show the login section
  document.getElementById("home").classList.add("hidden");
  document.getElementById("login").classList.remove("hidden");
  // Reset the matches list
  document.getElementById("matches-list").innerHTML = "";
  // Reset profile browsing state
  profiles = [];
  currentIndex = 0;
});

// Role selection
document.getElementById("login-farmer").addEventListener("click", async () => {
  currentUserId = "farmer-1"; // Replace with actual auth
  document.getElementById("login").classList.add("hidden");
  document.getElementById("home").classList.remove("hidden");
  
  // Fetch profiles from API (investors for farmers)
  await loadProfiles("investor");
});

document.getElementById("login-investor").addEventListener("click", async () => {
  currentUserId = "investor-1"; // Replace with actual auth
  document.getElementById("login").classList.add("hidden");
  document.getElementById("home").classList.remove("hidden");
  
  // Fetch profiles from API (farmers for investors)
  await loadProfiles("farmer");
});

// Load profiles from API based on user type
async function loadProfiles(targetType) {
  try {
    showLoading("profile-card");
    
    // Fetch users from API
    const data = await fetchUsers();
    
    // Filter profiles based on target type
    if (targetType === "farmer") {
      // Farmers see investors
      profiles = data.investors || mockInvestorProfiles;
    } else {
      // Investors see farmers
      profiles = data.farmers || mockFarmerProfiles;
    }
    
    currentIndex = 0;
    showProfile(currentIndex);
  } catch (error) {
    console.error("Error loading profiles:", error);
    // Fallback to mock data
    profiles = targetType === "farmer" ? mockInvestorProfiles : mockFarmerProfiles;
    currentIndex = 0;
    showProfile(currentIndex);
  }
}

// Render a card
function showProfile(index) {
  const card = document.getElementById("profile-card");
  const profile = profiles[index];

  if (!profile) {
    card.innerHTML = `
      <div class="empty-state">
        <p>No more profiles to show.</p>
        <button id="reload-btn">Reload</button>
      </div>
    `;
    const reloadBtn = document.getElementById("reload-btn");
    if (reloadBtn) reloadBtn.addEventListener("click", () => {
      currentIndex = 0;
      if (profiles.length > 0) showProfile(currentIndex);
    });
    return;
  }

  // Farmer card (no label for Name & Age)
  if (profile.type === "farmer") {
    card.innerHTML = `
      <img src="${profile.img}" alt="${profile.name}" />
      <h2>${profile.name}</h2>
      <p><strong>Location:</strong> ${profile.location}</p>
      <p><strong>Experience:</strong> ${profile.experience}</p>
      <p><strong>Pitch:</strong> ${profile.pitch}</p>
    `;
  }

  // Investor card (no label for Name & Age)
  if (profile.type === "investor") {
    card.innerHTML = `
      <img src="${profile.img}" alt="${profile.name}" />
      <h2>${profile.name}</h2>
      <p><strong>Location:</strong> ${profile.location}</p>
      <p><strong>Experience:</strong> ${profile.experience}</p>
      <p><strong>Looking For:</strong> ${profile.lookingFor}</p>
    `;
  }
}

// Swipe buttons
document.getElementById("swipe-left").addEventListener("click", async () => {
  // Record left swipe (not interested)
  const profile = profiles[currentIndex];
  if (profile && currentUserId) {
    await recordSwipe(currentUserId, profile.id, "left");
  }
  currentIndex++;
  showProfile(currentIndex);
});

document.getElementById("swipe-right").addEventListener("click", async () => {
  // Record right swipe (interested)
  const profile = profiles[currentIndex];
  if (profile && currentUserId) {
    const result = await recordSwipe(currentUserId, profile.id, "right");
    
    // If it's a match, add to matches list
    if (result && result.isMatch) {
      addMatch(profile);
    }
  }
  
  currentIndex++;
  showProfile(currentIndex);
});

// Refresh → back to first profile
document.getElementById("refresh").addEventListener("click", () => {
  currentIndex = 0;
  showProfile(currentIndex);
});

// Matches list rendering
function addMatch(profile) {
  const matchesList = document.getElementById("matches-list");
  const matchCard = document.createElement("div");
  matchCard.classList.add("match-card");
  matchCard.innerHTML = `
    <img src="${profile.img}" alt="${profile.name}" />
    <h3>${profile.name}</h3>
    <p>${profile.type === "farmer" ? profile.pitch : profile.lookingFor}</p>
  `;
  matchesList.appendChild(matchCard);
}
