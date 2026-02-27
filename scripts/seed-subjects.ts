/**
 * Seed DepEd K-12 subjects into the database.
 *
 * Usage: pnpm db:seed
 *
 * TODO: Implement with actual database client
 */

const SUBJECTS = [
  { code: 'math', name: 'Mathematics', nameFil: 'Matematika', colorHex: '#3B82F6' },
  { code: 'science', name: 'Science', nameFil: 'Agham', colorHex: '#10B981' },
  { code: 'english', name: 'English', nameFil: 'Ingles', colorHex: '#F59E0B' },
  { code: 'filipino', name: 'Filipino', nameFil: 'Filipino', colorHex: '#EF4444' },
  {
    code: 'araling_panlipunan',
    name: 'Araling Panlipunan',
    nameFil: 'Araling Panlipunan',
    colorHex: '#8B5CF6',
  },
  { code: 'tle', name: 'Technology and Livelihood Education', nameFil: 'TLE', colorHex: '#EC4899' },
  { code: 'mapeh', name: 'MAPEH', nameFil: 'MAPEH', colorHex: '#06B6D4' },
  {
    code: 'esp',
    name: 'Edukasyon sa Pagpapakatao',
    nameFil: 'Edukasyon sa Pagpapakatao',
    colorHex: '#84CC16',
  },
  { code: 'mother_tongue', name: 'Mother Tongue', nameFil: 'Mother Tongue', colorHex: '#F97316' },
];

const GRADE_LEVELS = Array.from({ length: 12 }, (_, i) => i + 1);

async function seed() {
  console.log('Seeding subjects...');

  for (const subject of SUBJECTS) {
    for (const grade of GRADE_LEVELS) {
      for (const quarter of [1, 2, 3, 4]) {
        console.log(`  ${subject.name} - Grade ${grade} - Q${quarter}`);
        // TODO: Insert into database
      }
    }
  }

  console.log(`Seeded ${SUBJECTS.length * GRADE_LEVELS.length * 4} subject entries.`);
}

seed().catch(console.error);
