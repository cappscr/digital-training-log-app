import type { StrengthExercisesFormValues } from './strengthExercisesSchema';

export const buildSubmitPayload = (values: StrengthExercisesFormValues) => {
  return {
    exercises: values.exercises
      .flatMap((exercise) =>
        exercise.schemes.map((scheme) => ({
          name: exercise.name,
          ...scheme,
          weight: scheme.bodyweight ? null : scheme.weight,
          weight_unit: scheme.bodyweight ? null : scheme.weight_unit,
        })),
      )
      .map((exercise, index) => ({
        ...exercise,
        position: index + 1,
      })),
  };
};
