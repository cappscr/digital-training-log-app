export const SPORT_DETAIL_TYPES = {
  RunningTrainingSession: 'running',
  CrossTrainingSession: 'cross_training',
  StrengthTrainingSession: 'strength_training',
} as const;

export type SportDetailType =
  (typeof SPORT_DETAIL_TYPES)[keyof typeof SPORT_DETAIL_TYPES];
