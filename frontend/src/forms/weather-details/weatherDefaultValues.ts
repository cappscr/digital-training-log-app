import { type TrainingSession } from '@/hooks/useTrainingSessions';
import { type WeatherFormValues } from './weatherSchema';

export const defaultValuesFromSession = (
  session?: TrainingSession | null,
): WeatherFormValues => {
  return {
    temperature: session?.weather_conditions?.temperature ?? undefined,
    temperature_unit: session?.weather_conditions?.temperature_unit ?? null,
    humidity: session?.weather_conditions?.humidity ?? undefined,
    conditions: session?.weather_conditions?.conditions ?? '',
  };
};
