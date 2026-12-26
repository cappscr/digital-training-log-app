import { Link, useNavigate } from 'react-router';
import { Controller, useForm, useWatch } from 'react-hook-form';
import { mutate } from 'swr';
import { zodResolver } from '@hookform/resolvers/zod';
import { Button, buttonVariants } from '@/components/ui/button';
import {
  Field,
  FieldError,
  FieldGroup,
  FieldLabel,
  FieldSet,
} from '@/components/ui/field';
import { Textarea } from '@/components/ui/textarea';
import { CrossTrainingActivityField } from '../CrossTrainingActivityField';
import { DateAndTimePicker } from '../DateAndTimePicker';
import { DurationInput } from '../DurationInput';
import { IndoorOrOutdoorSelector } from '../IndoorOrOutdoorSelector';
import { RootFormErrorsAlert } from '../RootFormErrorsAlert';
import { SportSelectorField } from '../SportSelectorField';
import { RunningFields } from './RunningFields';
import { CrossTrainingFields } from './CrossTrainingFields';
import { StrengthFields } from './StrengthFields';
import {
  logTrainingSessionFormSchema,
  type LogTrainingSessionFormValues,
} from './logTrainingSessionSchemas';
import {
  defaultValuesFromSession,
  defaultsForSport,
} from './logTrainingSessionDefaultValues';
import { buildSubmitPayload } from './logTrainingSessionBuildSubmitPayload';
import { UNEXPECTED_ERROR_MESSAGE } from '../errors';
import { apiClient, isApiError } from '@/lib/fetcher';
import { toISODateString, toSentenceCase } from '@/lib/utils';
import { successToast } from '@/lib/toasts';
import { useCurrentUser } from '@/hooks/useCurrentUser';
import {
  TRAINING_SESSIONS_KEY,
  type TrainingSession,
} from '@/hooks/useTrainingSessions';

interface LogTrainingSessionFormProps {
  trainingSessionToEdit?: TrainingSession | null;
}

export const LogTrainingSessionForm = ({
  trainingSessionToEdit = null,
}: LogTrainingSessionFormProps) => {
  const navigate = useNavigate();
  const isEditMode = !!trainingSessionToEdit;
  const { user } = useCurrentUser();
  const defaultDistanceUnit =
    (trainingSessionToEdit?.sport_details_type !== 'StrengthTrainingSession'
      ? trainingSessionToEdit?.sport_details.distance_unit
      : null) ??
    user?.settings.default_distance_unit ??
    'mi';
  const defaultElevationUnit =
    (trainingSessionToEdit?.sport_details_type !== 'StrengthTrainingSession'
      ? trainingSessionToEdit?.sport_details.elevation_unit
      : null) ??
    user?.settings.default_elevation_unit ??
    'ft';

  const form = useForm<LogTrainingSessionFormValues>({
    resolver: zodResolver(logTrainingSessionFormSchema),
    defaultValues: defaultValuesFromSession(trainingSessionToEdit),
  });

  const [sport] = useWatch({
    control: form.control,
    name: ['type'],
  });

  async function handleSubmit(data: LogTrainingSessionFormValues) {
    const trainingSessionId = trainingSessionToEdit?.id ?? crypto.randomUUID();
    const sportDetailsId =
      trainingSessionToEdit?.sport_details.id ?? crypto.randomUUID();

    try {
      await apiClient<{ trainingSession: TrainingSession }>(
        trainingSessionToEdit ? 'PUT' : 'POST',
        trainingSessionToEdit
          ? `/training_sessions/${trainingSessionId}`
          : '/training_sessions',
        {
          training_session: {
            ...buildSubmitPayload(data, trainingSessionId, sportDetailsId),
          },
        },
      );
      if (trainingSessionToEdit) {
        await mutate(`/training_sessions/${trainingSessionId}`);
      }
      await mutate(
        (key) =>
          typeof key === 'string' && key.startsWith(TRAINING_SESSIONS_KEY),
      );
      successToast(
        trainingSessionToEdit
          ? 'Training session updated successfully'
          : 'Training session logged successfully',
      );
      if (data.type === 'strength_training') {
        navigate(`/training-sessions/${trainingSessionId}/exercises`);
      } else if (data.indoor_or_outdoor === 'indoor') {
        navigate(`/training-sessions?to=${toISODateString(data.date)}`);
      } else {
        navigate(`/training-sessions/${trainingSessionId}/weather`);
      }
    } catch (apiError) {
      if (isApiError(apiError) && apiError.status === 422) {
        const errors = apiError.data?.errors;
        const field = errors?.[0]?.pointer.replace(
          /^#\/training_session(?:\/sport_details)?\/?/,
          '',
        );
        const message = errors?.[0]
          ? toSentenceCase([field, errors[0].detail].filter(Boolean).join(' '))
          : UNEXPECTED_ERROR_MESSAGE;
        form.setError('root', { message });
      } else {
        form.setError('root', { message: UNEXPECTED_ERROR_MESSAGE });
      }
    }
  }

  return (
    <>
      {form.formState.errors.root && (
        <RootFormErrorsAlert
          errorMessage={form.formState.errors.root.message ?? ''}
        />
      )}
      <form
        key={trainingSessionToEdit?.id ?? 'new'}
        id="log-workout-form"
        className="flex w-full flex-col gap-4"
        onSubmit={form.handleSubmit(handleSubmit)}
      >
        <FieldGroup>
          <FieldSet>
            <FieldGroup>
              <DateAndTimePicker
                control={form.control}
                formId="log-workout-form"
                dateName="date"
                timeName="time"
                allowFutureDates={false}
              />

              <SportSelectorField
                control={form.control}
                formId="log-workout-form"
                name="type"
                disabled={isEditMode}
                onSportChange={(nextSport) => {
                  const current = form.getValues();
                  form.reset({
                    date: current.date,
                    time: current.time,
                    indoor_or_outdoor:
                      nextSport === 'running' ? 'outdoor' : 'indoor',
                    duration: current.duration,
                    notes: current.notes,
                    ...defaultsForSport(nextSport),
                  });
                }}
              />
              <IndoorOrOutdoorSelector
                control={form.control}
                formId="log-workout-form"
                name="indoor_or_outdoor"
              />
              {sport === 'cross_training' && (
                <CrossTrainingActivityField
                  control={form.control}
                  formId="log-workout-form"
                  name="activity"
                />
              )}
              <DurationInput
                control={form.control}
                formId="log-workout-form"
                name="duration"
              />
              {sport === 'running' && (
                <RunningFields
                  form={form}
                  defaultUnits={{
                    distance: defaultDistanceUnit,
                    elevation: defaultElevationUnit,
                  }}
                />
              )}
              {sport === 'cross_training' && (
                <CrossTrainingFields
                  form={form}
                  defaultUnits={{
                    distance: defaultDistanceUnit,
                    elevation: defaultElevationUnit,
                  }}
                />
              )}
              {sport === 'strength_training' && <StrengthFields form={form} />}
              <Controller
                name="notes"
                control={form.control}
                render={({ field, fieldState }) => (
                  <Field data-invalid={fieldState.invalid}>
                    <FieldLabel htmlFor="log-workout-form-notes">
                      Notes
                    </FieldLabel>
                    <Textarea
                      {...field}
                      id="log-workout-form-notes"
                      aria-invalid={fieldState.invalid}
                      placeholder="Add any notes about the workout"
                    />
                    {fieldState.invalid && (
                      <FieldError errors={[fieldState.error]} />
                    )}
                  </Field>
                )}
              />
            </FieldGroup>
          </FieldSet>
          <Field orientation="horizontal">
            <Button type="submit" disabled={form.formState.isSubmitting}>
              {trainingSessionToEdit
                ? 'Update training session'
                : 'Save training session'}
            </Button>
            <Link
              to="/training-sessions"
              className={buttonVariants({
                variant: 'outline',
                size: 'default',
              })}
            >
              Cancel
            </Link>
          </Field>
        </FieldGroup>
      </form>
    </>
  );
};
