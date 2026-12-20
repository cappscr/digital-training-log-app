import * as z from 'zod';

export const weatherDetailsFormSchema = z
  .object({
    temperature: z.number().optional().nullable(),
    temperature_unit: z.enum(['f', 'c']).nullable().optional(),
    humidity: z
      .number({ error: 'Enter an integer between 0 and 100' })
      .nullable()
      .optional(),
    conditions: z.string().nullable().optional(),
  })
  .refine(
    (data) =>
      data.temperature == null ||
      Math.round(data.temperature * 10) / 10 === data.temperature,
    {
      message: 'Use at most one decimal place',
      path: ['temperature'],
    },
  )
  .refine(
    (data) =>
      typeof data.temperature !== 'number' || data.temperature_unit != null,
    {
      message: 'Unit must be specified if temperature is provided',
      path: ['temperature_unit'],
    },
  )
  .refine(
    (data) =>
      data.humidity == null ||
      (Number.isInteger(data.humidity) &&
        data.humidity >= 0 &&
        data.humidity <= 100),
    {
      message: 'Enter an integer between 0 and 100',
      path: ['humidity'],
    },
  );

export type WeatherDetailsFormValues = z.infer<typeof weatherDetailsFormSchema>;
