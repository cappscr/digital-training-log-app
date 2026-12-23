import * as z from 'zod';

export const strengthExercisesSchema = z.object({
  exercises: z
    .array(
      z.object({
        name: z
          .string()
          .trim()
          .min(1, { message: 'Enter an exercise name' })
          .max(100, {
            message: 'Exercise name must be less than 100 characters',
          }),
        schemes: z
          .array(
            z
              .object({
                sets: z.int().positive('Sets must be greater than 0'),
                reps: z.int().positive('Reps must be greater than 0'),
                bodyweight: z.boolean().optional(),
                weight: z
                  .number()
                  .positive('Weight must be greater than 0')
                  .refine((n) => Math.round(n * 10) / 10 === n, {
                    message: 'Use at most one decimal place',
                  })
                  .nullable()
                  .optional(),
                weight_unit: z.enum(['kg', 'lbs']).nullable().optional(),
                id: z.string().optional(),
              })
              .refine(
                (data) =>
                  data.bodyweight ? data.weight == null : data.weight != null,
                {
                  message:
                    'Weight must be specified or bodyweight must be toggled',
                  path: ['weight'],
                },
              ),
          )
          .min(1, { message: 'Add at least one set, rep, and weight scheme' }),
      }),
    )
    .min(1, { message: 'Add at least one exercise' }),
});

export type StrengthExercisesFormValues = z.infer<
  typeof strengthExercisesSchema
>;
