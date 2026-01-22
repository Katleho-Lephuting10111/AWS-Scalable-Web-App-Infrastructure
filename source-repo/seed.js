const { createUser } = require('./db');

const initialUsers = [
  {
    id: 'farmer-1',
    name: 'Lerato Ramaphosa, 32',
    type: 'farmer',
    location: 'South Africa, Limpopo',
    experience: '18 years in maize, pepper, and red bean farming',
    pitch: 'Seeking a R250,000 cash injection to acquire additional land in exchange for a 7.8% equity stake.',
    img: './Farmer Lerato.png'
  },
  {
    id: 'farmer-2',
    name: 'Muziwakhe Matlala, 37',
    type: 'farmer',
    location: 'Zambia, Lusaka',
    experience: '20 years in poultry production',
    pitch: 'Seeking R1.2 million in funding to upgrade production facilities in exchange for a 25% equity stake.',
    img: './Farmer Muzi.png'
  },
  {
    id: 'farmer-3',
    name: 'Puleng Manaka, 24',
    type: 'farmer',
    location: 'Lesotho, Maseru',
    experience: '6 years in cabbage, carrot, and onion farming',
    pitch: 'Seeking R500,000 in capital to expand operations into South Africa in exchange for a 28% equity stake.',
    img: './Farmer Puleng.jpg'
  },
  {
    id: 'investor-1',
    name: 'Katleho Lephuting, 27',
    type: 'investor',
    location: 'South Africa, Gauteng',
    experience: '9 years in investment banking',
    pitch: 'Small-scale beef farmers interested in transitioning to commercial operations.',
    img: './Investor Kat.png'
  },
  {
    id: 'investor-2',
    name: 'Iman Oguwe, 29',
    type: 'investor',
    location: 'Namibia, Windhoek',
    experience: '7 years in accounting information systems',
    pitch: 'Women-led poultry and piggery businesses aiming to scale operations across Africa.',
    img: './Investor Iman.jpg'
  },
  {
    id: 'investor-3',
    name: 'Tony Steenkamp, 51',
    type: 'investor',
    location: 'South Africa, Western Cape',
    experience: '24 years in private equity and real estate',
    pitch: 'Sustainable farms seeking access to Asian markets.',
    img: './Investor Tony.jpg'
  }
];

async function seedDatabase() {
  try {
    for (const user of initialUsers) {
      await createUser(user);
      console.log(`Created user: ${user.name}`);
    }
    console.log('Database seeded successfully!');
  } catch (error) {
    console.error('Error seeding database:', error);
  }
}

seedDatabase();