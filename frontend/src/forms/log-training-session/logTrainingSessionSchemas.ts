import * as z from 'zod';
import { parseDuration } from '@/lib/utils';
import { SPORT_DETAIL_TYPES } from '@/constants/sportDetails';

export const logTrainingSessionFormSchema = z.object({
  date: z.date({ error: 'Select a date' }),
  time: z.string().optional(),
  indoor_or_outdoor: z.enum(['indoor', 'outdoor']),
  duration: z
    .string()
    .refine((value) => !value.trim() || parseDuration(value) !== null, {
      message: 'Enter a valid duration (e.g. 1:30:00 or 45:30)',
    }),
  notes: z.string().optional(),
  type: z.enum(Object.values(SPORT_DETAIL_TYPES)),
});

export type LogTrainingSessionFormValues = z.infer<
  typeof logTrainingSessionFormSchema
>;
