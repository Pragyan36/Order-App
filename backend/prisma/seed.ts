import { PrismaClient, Role, TableStatus } from '@prisma/client';
import * as bcrypt from 'bcrypt';

const prisma = new PrismaClient();

const IMAGES = {
  restaurantCover:
    'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=1200&h=600&fit=crop&q=80',
  restaurantLogo:
    'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=400&h=400&fit=crop&q=80',
  categories: {
    Starters:
      'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?w=600&h=400&fit=crop&q=80',
    'Main Course':
      'https://images.unsplash.com/photo-1585937421612-70a008356fbe?w=600&h=400&fit=crop&q=80',
    Breads:
      'https://images.unsplash.com/photo-1628840042765-356cda07504e?w=600&h=400&fit=crop&q=80',
    Desserts:
      'https://images.unsplash.com/photo-1589301760015-d929f3979dbc?w=600&h=400&fit=crop&q=80',
    Beverages:
      'https://images.unsplash.com/photo-1623065422902-30a2d299bbe4?w=600&h=400&fit=crop&q=80',
  } as Record<string, string>,
  menuItems: {
    'Paneer Tikka':
      'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?w=800&h=600&fit=crop&q=80',
    'Chicken Tikka':
      'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?w=800&h=600&fit=crop&q=80',
    'Butter Chicken':
      'https://images.unsplash.com/photo-1603894584373-5ac82fdb2a09?w=800&h=600&fit=crop&q=80',
    'Dal Makhani':
      'https://images.unsplash.com/photo-1546833999-b9f581a1996d?w=800&h=600&fit=crop&q=80',
    Biryani:
      'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?w=800&h=600&fit=crop&q=80',
    Naan: 'https://images.unsplash.com/photo-1628840042765-356cda07504e?w=800&h=600&fit=crop&q=80',
    'Gulab Jamun':
      'https://images.unsplash.com/photo-1589301760015-d929f3979dbc?w=800&h=600&fit=crop&q=80',
    'Mango Lassi':
      'https://images.unsplash.com/photo-1623065422902-30a2d299bbe4?w=800&h=600&fit=crop&q=80',
  } as Record<string, string>,
};

async function main() {
  console.log('Seeding database...');

  const passwordHash = await bcrypt.hash('password123', 12);
  const customerPasswordHash = await bcrypt.hash('123', 12);

  const demoCompany = await prisma.company.upsert({
    where: { slug: 'spice-garden-group' },
    update: {
      appName: 'Spice Garden',
      packageName: 'com.tricore.spicegardengroup',
      launchCode: 'DEMO-SPICE',
    },
    create: {
      name: 'Spice Garden Group',
      slug: 'spice-garden-group',
      code: 'SPICEGARD',
      appName: 'Spice Garden',
      packageName: 'com.tricore.spicegardengroup',
      launchCode: 'DEMO-SPICE',
      contactEmail: 'info@spicegarden.com',
      contactPhone: '+919876543210',
    },
  });

  await prisma.user.upsert({
    where: { email: 'tricore@tricore.com' },
    update: {},
    create: {
      email: 'tricore@tricore.com',
      passwordHash,
      firstName: 'Tricore',
      lastName: 'Admin',
      role: Role.SUPER_ADMIN,
    },
  });

  const restaurant = await prisma.restaurant.upsert({
    where: { slug: 'spice-garden' },
    update: {
      companyId: demoCompany.id,
      logo: IMAGES.restaurantLogo,
      coverImage: IMAGES.restaurantCover,
    },
    create: {
      companyId: demoCompany.id,
      name: 'Spice Garden',
      slug: 'spice-garden',
      description: 'Premium Indian cuisine restaurant',
      phone: '+919876543210',
      email: 'info@spicegarden.com',
      address: '123 Food Street, Mumbai',
      taxRate: 5,
      serviceChargeRate: 10,
      logo: IMAGES.restaurantLogo,
      coverImage: IMAGES.restaurantCover,
    },
  });

  const branch = await prisma.branch.upsert({
    where: { id: 'seed-branch-1' },
    update: {},
    create: {
      id: 'seed-branch-1',
      restaurantId: restaurant.id,
      name: 'Main Branch',
      address: '123 Food Street, Mumbai',
    },
  });

  const admin = await prisma.user.upsert({
    where: { email: 'admin@orderplace.com' },
    update: {},
    create: {
      email: 'admin@orderplace.com',
      passwordHash,
      firstName: 'Admin',
      lastName: 'User',
      role: Role.ADMIN,
      restaurantId: restaurant.id,
      branchId: branch.id,
    },
  });

  await prisma.user.upsert({
    where: { email: 'staff@orderplace.com' },
    update: {},
    create: {
      email: 'staff@orderplace.com',
      passwordHash,
      firstName: 'Raj',
      lastName: 'Kumar',
      role: Role.STAFF,
      restaurantId: restaurant.id,
      branchId: branch.id,
    },
  });

  await prisma.user.upsert({
    where: { email: 'kitchen@orderplace.com' },
    update: {},
    create: {
      email: 'kitchen@orderplace.com',
      passwordHash,
      firstName: 'Chef',
      lastName: 'Anand',
      role: Role.KITCHEN,
      restaurantId: restaurant.id,
      branchId: branch.id,
    },
  });

  await prisma.user.upsert({
    where: { email: 'order@orderplace.com' },
    update: { passwordHash: customerPasswordHash },
    create: {
      email: 'order@orderplace.com',
      passwordHash: customerPasswordHash,
      firstName: 'Customer',
      lastName: 'Demo',
      role: Role.CUSTOMER,
    },
  });

  const categories = [
    { name: 'Starters', sortOrder: 1 },
    { name: 'Main Course', sortOrder: 2 },
    { name: 'Breads', sortOrder: 3 },
    { name: 'Desserts', sortOrder: 4 },
    { name: 'Beverages', sortOrder: 5 },
  ];

  const createdCategories: Record<string, string> = {};

  for (const cat of categories) {
    const categoryId = `seed-cat-${cat.name.toLowerCase().replace(/\s/g, '-')}`;
    const category = await prisma.category.upsert({
      where: { id: categoryId },
      update: { image: IMAGES.categories[cat.name] },
      create: {
        id: categoryId,
        restaurantId: restaurant.id,
        name: cat.name,
        sortOrder: cat.sortOrder,
        image: IMAGES.categories[cat.name],
      },
    });
    createdCategories[cat.name] = category.id;
  }

  const menuItems = [
    {
      name: 'Paneer Tikka',
      category: 'Starters',
      price: 280,
      isVegetarian: true,
      description: 'Grilled cottage cheese with spices',
    },
    {
      name: 'Chicken Tikka',
      category: 'Starters',
      price: 320,
      description: 'Tender chicken marinated in yogurt and spices',
    },
    {
      name: 'Butter Chicken',
      category: 'Main Course',
      price: 450,
      description: 'Creamy tomato-based curry with tender chicken',
      isFeatured: true,
    },
    {
      name: 'Dal Makhani',
      category: 'Main Course',
      price: 280,
      isVegetarian: true,
      description: 'Slow-cooked black lentils in creamy sauce',
    },
    {
      name: 'Biryani',
      category: 'Main Course',
      price: 380,
      description: 'Fragrant basmati rice with spiced meat',
      isFeatured: true,
    },
    {
      name: 'Naan',
      category: 'Breads',
      price: 60,
      isVegetarian: true,
      description: 'Soft leavened flatbread',
    },
    {
      name: 'Gulab Jamun',
      category: 'Desserts',
      price: 120,
      isVegetarian: true,
      description: 'Sweet milk dumplings in sugar syrup',
    },
    {
      name: 'Mango Lassi',
      category: 'Beverages',
      price: 100,
      isVegetarian: true,
      description: 'Refreshing yogurt drink with mango',
    },
  ];

  for (const item of menuItems) {
    const itemId = `seed-item-${item.name.toLowerCase().replace(/\s/g, '-')}`;
    await prisma.menuItem.upsert({
      where: { id: itemId },
      update: { image: IMAGES.menuItems[item.name] },
      create: {
        id: itemId,
        restaurantId: restaurant.id,
        categoryId: createdCategories[item.category],
        name: item.name,
        description: item.description,
        price: item.price,
        image: IMAGES.menuItems[item.name],
        isVegetarian: item.isVegetarian ?? false,
        isFeatured: item.isFeatured ?? false,
      },
    });
  }

  const tableNumbers = ['T01', 'T02', 'T03', 'T04', 'T05', 'T06'];
  const statuses: TableStatus[] = [
    TableStatus.OCCUPIED,
    TableStatus.AVAILABLE,
    TableStatus.RESERVED,
    TableStatus.AVAILABLE,
    TableStatus.OCCUPIED,
    TableStatus.CLEANING,
  ];

  for (let i = 0; i < tableNumbers.length; i++) {
    await prisma.table.upsert({
      where: { qrCode: `QR-${tableNumbers[i]}` },
      update: {},
      create: {
        restaurantId: restaurant.id,
        branchId: branch.id,
        number: tableNumbers[i],
        qrCode: `QR-${tableNumbers[i]}`,
        capacity: 4,
        status: statuses[i],
      },
    });
  }

  console.log('Seed completed with food images!');
  console.log('Tricore Super Admin: tricore@tricore.com / password123');
  console.log('Customer: order@orderplace.com / 123');
  console.log('Admin: admin@orderplace.com / password123');
  console.log('Staff: staff@orderplace.com / password123');
  console.log('Kitchen: kitchen@orderplace.com / password123');
  console.log(`Restaurant ID: ${restaurant.id}`);
  console.log(`Admin ID: ${admin.id}`);
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
