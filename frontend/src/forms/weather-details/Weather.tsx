import { useEffect } from 'react';
import { Link, useNavigate, useOutletContext } from 'react-router';
import { useForm } from 'react-hook-form';
import { mutate } from 'swr';
import { cn } from 'cn';
import { zodResolver } from '@hookform/resolvers/zod';
import { useCurrentUser } from '@/hooks/useCurrentUser';
import { apiClient, isApiError } from '@/lib/fetcher';
import {
  TRAINING_SESSIONS_KEY,
  type TrainingSession,
  type Weather,
} from '@/hooks/useTrainingSessions';
import { successToast, errorToast } from '@/lib/toasts';
import { toSentenceCase } from '@/lib/utils';
import { Button, buttonVariants } from '@/components/ui/button';
import { Field } from '@/components/ui/field';

import { UNEXPECTED_ERROR_MESSAGE } from '../errors';
import { RootFormErrorsAlert } from '../RootFormErrorsAlert';

import { WeatherFields } from './WeatherFields';
import { weatherSchema, type WeatherFormValues } from './weatherSchema';
import { defaultValuesFromSession } from './weatherDefaultValues';

export const WeatherDetailsForm = () => {
  const { user } = useCurrentUser();
  const { trainingSessionToEdit } = useOutletContext<{
    trainingSessionToEdit: TrainingSession;
  }>();
  const hasWeather = trainingSessionToEdit.weather !== null;
  const navigate = useNavigate();

  const defaultTemperatureUnit =
    trainingSessionToEdit?.weather?.temperature_unit ??
    user?.settings.default_temperature_unit ??
    'f';

  const form = useForm<WeatherFormValues>({
    resolver: zodResolver(weatherSchema),
    defaultValues: defaultValuesFromSession(trainingSessionToEdit),
  });

  async function handleSubmit(data: WeatherFormValues) {
    const weatherId = trainingSessionToEdit.weather?.id ?? crypto.randomUUID();

    try {
      await apiClient<{ weather: Weather }>(
        hasWeather ? 'PATCH' : 'POST',
        `/training_sessions/${trainingSessionToEdit.id}/weather`,
        {
          weather: {
            // If the weather already exists, we don't need to include the id
            ...(hasWeather ? {} : { id: weatherId }),
            ...data,
          },
        },
      );
      await mutate(`/training_sessions/${trainingSessionToEdit.id}`);
      await mutate(
        (key) =>
          typeof key === 'string' && key.startsWith(TRAINING_SESSIONS_KEY),
      );
      successToast(
        `Training session weather ${hasWeather ? 'updated' : 'saved'}`,
      );
      navigate(`/training-sessions?to=${trainingSessionToEdit.session_date}`);
    } catch (apiError) {
      if (
        isApiError(apiError) &&
        (apiError.status === 422 || apiError.status === 409)
      ) {
        const errors = apiError.data?.errors;
        const field = errors?.[0]?.pointer.replace(/^#\/weather\/?/, '');
        const message = errors?.[0]
          ? toSentenceCase([field, errors[0].detail].filter(Boolean).join(' '))
          : (apiError.data?.detail ?? UNEXPECTED_ERROR_MESSAGE);
        form.setError('root', { message });
      } else {
        form.setError('root', { message: UNEXPECTED_ERROR_MESSAGE });
      }
    }
  }

  useEffect(() => {
    if (trainingSessionToEdit.location_type !== 'indoor') return;

    errorToast(
      'Weather conditions are not available for indoor training sessions.',
    );

    navigate(`/training-sessions/${trainingSessionToEdit.id}/edit`, {
      replace: true,
    });
  }, [trainingSessionToEdit.id, trainingSessionToEdit.location_type, navigate]);

  if (trainingSessionToEdit.location_type === 'indoor') {
    return null;
  }

  return (
    <>
      {form.formState.errors.root && (
        <RootFormErrorsAlert
          errorMessage={form.formState.errors.root.message ?? ''}
        />
      )}
      <form
        key={trainingSessionToEdit.id}
        id="weather-conditions-form"
        className="flex w-full flex-col gap-4"
        onSubmit={form.handleSubmit(handleSubmit)}
      >
        <WeatherFields defaultUnit={defaultTemperatureUnit} form={form} />
        <Field orientation="horizontal">
          <Button type="submit" disabled={form.formState.isSubmitting}>
            {hasWeather ? 'Update' : 'Save'}
          </Button>
          <Link
            to={`/training-sessions?to=${trainingSessionToEdit.session_date}`}
            className={cn(
              buttonVariants({
                variant: 'outline',
                size: 'default',
              }),
            )}
          >
            Skip and continue
          </Link>
          <Link
            to={`/training-sessions/${trainingSessionToEdit.id}/edit`}
            className={cn(
              buttonVariants({
                variant: 'ghost',
                size: 'default',
              }),
            )}
          >
            Back to edit training session
          </Link>
        </Field>
      </form>
    </>
  );
};
