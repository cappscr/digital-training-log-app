import * as z from 'zod';

export const runningShoeFormSchema = z.object({
  brand: z.string().min(1),
  model: z.string().min(1),
  nickname: z.string().optional().nullable(),
  date_first_used: z.date().nullable(),
});

export type RunningShoeFormValues = z.infer<typeof runningShoeFormSchema>;
