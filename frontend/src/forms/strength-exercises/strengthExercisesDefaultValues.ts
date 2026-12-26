import type { StrengthExercisesFormValues } from './strengthExercisesSchema';
import type {
  TrainingSession,
  StrengthTrainingSession,
} from '@/hooks/useTrainingSessions';
import type { StrengthTrainingExercise } from '@/hooks/useTrainingSessions';

export const defaultValuesFromSession = (
  session?: TrainingSession | null,
): StrengthExercisesFormValues => {
  if (!session || session.sport_details_type !== 'StrengthTrainingSession')
    return {
      exercises: [],
    };

  const d = session.sport_details as StrengthTrainingSession;
  const setsByExercise = new Map<
    string,
    Omit<StrengthTrainingExercise, 'name'>[]
  >();

  for (const { name, ...scheme } of d.exercises) {
    const schemes = setsByExercise.get(name);
    if (schemes) schemes.push(scheme);
    else setsByExercise.set(name, [scheme]);
  }
  return {
    exercises: Array.from(setsByExercise.entries()).map(([name, schemes]) => ({
      name,
      schemes,
    })),
  };
};

export const blankStrengthExerciseScheme = (
  defaultWeightUnit: 'lbs' | 'kg',
): StrengthExercisesFormValues['exercises'][number]['schemes'][number] => ({
  id: crypto.randomUUID(),
  sets: 1,
  reps: 1,
  bodyweight: true,
  weight: null,
  weight_unit: defaultWeightUnit,
});
