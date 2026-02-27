export type ModelTier = 'haiku' | 'sonnet' | 'opus';

export const MODEL_IDS = {
  haiku: 'claude-haiku-4-5-20251001',
  sonnet: 'claude-sonnet-4-5-20250929',
  opus: 'claude-opus-4-6',
} as const;

export type PromptCategory =
  | 'greeting'
  | 'simple_qa'
  | 'definition'
  | 'explanation'
  | 'problem_solving'
  | 'essay_review'
  | 'complex_analysis'
  | 'project_planning'
  | 'creative_writing'
  | 'code_help'
  | 'multi_step'
  | 'curriculum_deep';

export interface ComplexityScore {
  tokenEstimate: number;
  reasoningDepth: number;
  subjectSpecificity: number;
  contextWindowNeed: number;
  safetySensitivity: number;
  category: PromptCategory;
  totalScore: number;
  recommendedTier: ModelTier;
}

export interface AIRequest {
  userId: string;
  prompt: string;
  subject?: string;
  gradeLevel?: number;
  projectId?: string;
  conversationHistory?: Array<{ role: 'user' | 'assistant'; content: string }>;
  files?: string[];
}

export interface AIResponse {
  response: string;
  modelUsed: string;
  tokensUsed: number;
  complexityScore?: number;
  category?: PromptCategory;
  cached: boolean;
  elapsedMs?: number;
  error?: string;
  message?: string;
  upgradeUrl?: string;
}
