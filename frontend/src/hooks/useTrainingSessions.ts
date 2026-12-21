import useSWR, { mutate } from 'swr';
import useSWRMutation from 'swr/mutation';
import { apiClient, type ApiError } from '@/lib/fetcher';
import { toISODateString } from '@/lib/utils';

type LocationType = 'outdoor' | 'indoor';
export type SportDetailsType =
  'RunningTrainingSession' | 'CrossTrainingSession' | 'StrengthTrainingSession';

export type StrengthTrainingExercise = {
  id: string;
  name: string;
  sets: number;
  reps: number;
  bodyweight: boolean;
  weight: number | null;
  weight_unit: 'lbs' | 'kg' | null;
  position: number;
};

export type StrengthTrainingSession = {
  id: string;
  average_heart_rate: number | null;
  volume_load: number | null;
  volume_load_unit: 'lbs' | 'kg' | null;
  exercises: StrengthTrainingExercise[];
};

export type CrossTrainingSession = {
  id: string;
  activity: string;
  distance: number | null;
  distance_unit: 'mi' | 'km' | null;
  elevation_gain: number | null;
  elevation_unit: 'ft' | 'm' | null;
  average_heart_rate: number | null;
};

export type RunningTrainingSession = {
  id: string;
  distance: number | null;
  distance_unit: 'mi' | 'km';
  elevation_gain: number | null;
  elevation_unit: 'ft' | 'm' | null;
  average_heart_rate: number | null;
  average_cadence: number | null;
};

export type WeatherConditions = {
  id: string;
  temperature: number | null;
  temperature_unit: 'f' | 'c' | null;
  humidity: number | null;
  conditions: string | null;
};

export type TrainingSession = {
  id: string;
  session_date: string;
  session_time: string | null;
  day_of_week: string;
  duration: string | null;
  location_type: LocationType;
  notes: string | null;
  weather_conditions: WeatherConditions | null;
} & (
  | {
      sport_details_type: 'RunningTrainingSession';
      sport_details: RunningTrainingSession;
    }
  | {
      sport_details_type: 'CrossTrainingSession';
      sport_details: CrossTrainingSession;
    }
  | {
      sport_details_type: 'StrengthTrainingSession';
      sport_details: StrengthTrainingSession;
    }
);

type TrainingSessionsResponse = {
  training_sessions: TrainingSession[];
};

type TrainingSessionResponse = {
  training_session: TrainingSession | null;
};

export const TRAINING_SESSIONS_KEY = '/training_sessions';

export const useTrainingSessions = ({ to }: { to: Date }) => {
  const { data, error, isLoading, mutate } = useSWR<TrainingSessionsResponse>(
    `${TRAINING_SESSIONS_KEY}?to=${toISODateString(to)}`,
  );

  return {
    training_sessions: data?.training_sessions ?? [],
    error,
    isLoading,
    mutate,
  };
};

export const useTrainingSession = (trainingSessionId?: string) => {
  const { data, error, isLoading, mutate } = useSWR<TrainingSessionResponse>(
    trainingSessionId ? `${TRAINING_SESSIONS_KEY}/${trainingSessionId}` : null,
  );

  return {
    training_session: data?.training_session ?? null,
    error,
    isLoading,
    mutate,
  };
};

export const useDeleteTrainingSession = (trainingSessionId: string) => {
  const { trigger, error, isMutating } = useSWRMutation<
    undefined,
    ApiError,
    string
  >(
    `${TRAINING_SESSIONS_KEY}/${trainingSessionId}`,
    (path) => apiClient('DELETE', path),
    {
      populateCache: false,
      revalidate: false,
      onSuccess: async () => {
        await mutate(
          (key) =>
            typeof key === 'string' && key.startsWith(TRAINING_SESSIONS_KEY),
        );
        await mutate(
          `${TRAINING_SESSIONS_KEY}/${trainingSessionId}`,
          undefined,
          {
            revalidate: false,
          },
        );
      },
    },
  );

  return { deleteTrainingSession: trigger, error, isDeleting: isMutating };
};
