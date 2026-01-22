// Global state
let profiles = [];
let currentIndex = 0;
let currentUserId = null; // Will be set dynamically based on login

// Farmer profiles
const farmerProfiles = [
  {
    name: "Lerato Ramaphosa, 32",
    location: "South Africa, Limpopo",
    experience: "18 years in maize, pepper, and red bean farming",
    pitch: "Seeking a R250,000 cash injection to acquire additional land in exchange for a 7.8% equity stake.",
    img: "./Farmer Lerato.png",
    type: "farmer"
  },
  {
    name: "Muziwakhe Matlala, 37",
    location: "Zambia, Lusaka",
    experience: "20 years in poultry production",
    pitch: "Seeking R1.2 million in funding to upgrade production facilities in exchange for a 25% equity stake.",
    img: "./Farmer Muzi.png",
    type: "farmer"
  },
  {
    name: "Puleng Manaka, 24",
    location: "Lesotho, Maseru",
    experience: "6 years in cabbage, carrot, and onion farming",
    pitch: "Seeking R500,000 in capital to expand operations into South Africa in exchange for a 28% equity stake.",
    img: "./Farmer Puleng.jpg",
    type: "farmer"
  }
];

// Investor profiles (shown to farmers)
const investorProfiles = [
  {
    name: "Katleho Lephuting, 27",
    location: "South Africa, Gauteng",
    experience: "9 years in investment banking",
    lookingFor: "Small-scale beef farmers interested in transitioning to commercial operations.",
    img: "./Investor Kat.png",
    type: "investor"
  },
  {
    name: "Iman Oguwe, 29",
    location: "Namibia, Windhoek",
    experience: "7 years in accounting information systems",
    lookingFor: "Women-led poultry and piggery businesses aiming to scale operations across Africa.",
    img: "./Investor Iman.jpg",
    type: "investor"
  },
  {
    name: "Tony Steenkamp, 51",
    location: "South Africa, Western Cape",
    experience: "24 years in private equity and real estate",
    lookingFor: "Sustainable farms seeking access to Asian markets.",
    img: "./Investor Tony.jpg",
    type: "investor"
  }
];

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
document.getElementById("login-farmer").addEventListener("click", () => {
  currentUserId = "farmer-1"; // Replace with actual auth
  // Farmers should see investor cards
  profiles = investorProfiles;
  currentIndex = 0;
  showProfile(currentIndex);

  document.getElementById("login").classList.add("hidden");
  document.getElementById("home").classList.remove("hidden");
});

document.getElementById("login-investor").addEventListener("click", () => {
  currentUserId = "investor-1"; // Replace with actual auth
  // Investors should see farmer cards
  profiles = farmerProfiles;
  currentIndex = 0;
  showProfile(currentIndex);

  document.getElementById("login").classList.add("hidden");
  document.getElementById("home").classList.remove("hidden");
});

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
document.getElementById("swipe-left").addEventListener("click", () => {
  currentIndex++;
  showProfile(currentIndex);
});

document.getElementById("swipe-right").addEventListener("click", () => {
  // Optional: add to matches list on right swipe
  const profile = profiles[currentIndex];
  if (profile) addMatch(profile);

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
