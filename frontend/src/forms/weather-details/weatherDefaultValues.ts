import { type TrainingSession } from '@/hooks/useTrainingSessions';
import { type WeatherFormValues } from './weatherSchema';

export const defaultValuesFromSession = (
  session?: TrainingSession | null,
): WeatherFormValues => {
  return {
    temperature: session?.weather?.temperature ?? undefined,
    temperature_unit: session?.weather?.temperature_unit ?? null,
    humidity: session?.weather?.humidity ?? undefined,
    conditions: session?.weather?.conditions ?? '',
  };
};
