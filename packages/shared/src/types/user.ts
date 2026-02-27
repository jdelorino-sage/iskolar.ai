export type UserRole = 'student' | 'teacher' | 'parent' | 'admin' | 'superadmin';

export type SubscriptionTier = 'free' | 'basic' | 'premium' | 'school' | 'enterprise';

export interface User {
  id: string;
  email: string | null;
  phone: string | null;
  role: UserRole;
  firstName: string;
  lastName: string;
  displayName: string | null;
  avatarUrl: string | null;
  gradeLevel: number | null;
  schoolName: string | null;
  region: string | null;
  languagePref: string;
  subscription: SubscriptionTier;
  subscriptionExpiresAt: string | null;
  emailVerified: boolean;
  phoneVerified: boolean;
  mfaEnabled: boolean;
  parentId: string | null;
  parentalConsent: boolean;
  birthDate: string | null;
  createdAt: string;
  updatedAt: string;
}

export type PaymentStatus = 'pending' | 'completed' | 'failed' | 'refunded' | 'expired';

export type PaymentProvider = 'gcash' | 'maya' | 'stripe' | 'bank';

export type PlanDuration = 'monthly' | 'quarterly' | 'annual';
