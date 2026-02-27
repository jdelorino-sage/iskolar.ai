export type ProjectStatus = 'active' | 'completed' | 'archived' | 'paused';

export type SubjectCode =
  | 'math'
  | 'science'
  | 'english'
  | 'filipino'
  | 'araling_panlipunan'
  | 'tle'
  | 'mapeh'
  | 'esp'
  | 'mother_tongue'
  | 'general';

export type FileType = 'document' | 'image' | 'video' | 'audio' | 'archive' | 'other';

export interface Subject {
  id: string;
  code: SubjectCode;
  name: string;
  nameFil: string | null;
  description: string | null;
  gradeLevel: number;
  quarter: number | null;
  curriculumRef: string | null;
  iconUrl: string | null;
  colorHex: string | null;
}

export interface Project {
  id: string;
  userId: string;
  subjectId: string | null;
  title: string;
  description: string | null;
  status: ProjectStatus;
  tags: string[];
  colorHex: string;
  icon: string;
  dueDate: string | null;
  submittedAt: string | null;
  grade: string | null;
  feedback: string | null;
  aiInteractions: number;
  isShared: boolean;
  createdAt: string;
  updatedAt: string;
}

export interface Enrollment {
  id: string;
  userId: string;
  subjectId: string;
  progressPct: number;
  totalTimeMins: number;
  lastActivity: string | null;
  enrolledAt: string;
  completedAt: string | null;
}
