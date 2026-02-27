export const TIER_LIMITS = {
  free: {
    aiQueriesPerDay: 20,
    maxFileSize: 10_000_000, // 10 MB
    storageQuota: 524_288_000, // 500 MB
  },
  basic: {
    aiQueriesPerDay: 100,
    maxFileSize: 25_000_000, // 25 MB
    storageQuota: 2_147_483_648, // 2 GB
  },
  premium: {
    aiQueriesPerDay: Infinity,
    maxFileSize: 100_000_000, // 100 MB
    storageQuota: 10_737_418_240, // 10 GB
  },
  school: {
    aiQueriesPerDay: Infinity,
    maxFileSize: 100_000_000, // 100 MB
    storageQuota: 53_687_091_200, // 50 GB
  },
  enterprise: {
    aiQueriesPerDay: Infinity,
    maxFileSize: 100_000_000, // 100 MB
    storageQuota: 107_374_182_400, // 100 GB
  },
} as const;

export const ALLOWED_MIME_TYPES: Record<string, { ext: string; maxSize: number }> = {
  'application/pdf': { ext: '.pdf', maxSize: 25_000_000 },
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document': {
    ext: '.docx',
    maxSize: 25_000_000,
  },
  'application/vnd.openxmlformats-officedocument.presentationml.presentation': {
    ext: '.pptx',
    maxSize: 50_000_000,
  },
  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet': {
    ext: '.xlsx',
    maxSize: 25_000_000,
  },
  'text/plain': { ext: '.txt', maxSize: 5_000_000 },
  'image/jpeg': { ext: '.jpg', maxSize: 10_000_000 },
  'image/png': { ext: '.png', maxSize: 10_000_000 },
  'image/webp': { ext: '.webp', maxSize: 10_000_000 },
  'audio/mpeg': { ext: '.mp3', maxSize: 50_000_000 },
  'video/mp4': { ext: '.mp4', maxSize: 100_000_000 },
};

export const AI_MAX_TOKENS = {
  haiku: 1024,
  sonnet: 2048,
  opus: 4096,
} as const;

export const PERMISSIONS = {
  free: ['read:own', 'write:own', 'ai:limited'],
  basic: ['read:own', 'write:own', 'ai:basic'],
  premium: ['read:own', 'write:own', 'ai:unlimited'],
  teacher: ['read:own', 'read:students', 'write:own', 'ai:unlimited', 'grade:students'],
  parent: ['read:own', 'read:children', 'manage:children'],
  admin: ['read:all', 'write:all', 'manage:users', 'manage:billing'],
} as const;
