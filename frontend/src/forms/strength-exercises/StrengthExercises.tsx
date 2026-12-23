import { useEffect } from 'react';
import { Link, useNavigate, useOutletContext } from 'react-router';
import {
  Controller,
  useFieldArray,
  useForm,
  type Control,
  type UseFormSetValue,
} from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { cn } from 'cn';
import { PlusIcon } from 'lucide-react';
import { Button, buttonVariants } from '@/components/ui/button';
import { Field, FieldError, FieldLabel } from '@/components/ui/field';

import { UNEXPECTED_ERROR_MESSAGE } from '@/forms/errors';
import { RootFormErrorsAlert } from '@/forms/RootFormErrorsAlert';
import { StrengthTrainingExerciseGroup } from './StrengthTrainingExerciseGroup';
import {
  strengthExercisesSchema,
  type StrengthExercisesFormValues,
} from './strengthExercisesSchema';
import {
  blankStrengthExerciseScheme,
  defaultValuesFromSession,
} from './strengthExercisesDefaultValues';

import { useCurrentUser } from '@/hooks/useCurrentUser';
import type { TrainingSession } from '@/hooks/useTrainingSessions';
import { errorToast } from '@/lib/toasts';
import { apiClient } from '@/lib/fetcher';

export const StrengthExercisesForm = () => {
  const navigate = useNavigate();

  const { trainingSessionToEdit } = useOutletContext<{
    trainingSessionToEdit: TrainingSession;
  }>();
  const hasStrengthExercises =
    trainingSessionToEdit.sport_details_type === 'StrengthTrainingSession' &&
    trainingSessionToEdit.sport_details.exercises?.length > 0;

  const form = useForm<StrengthExercisesFormValues>({
    resolver: zodResolver(strengthExercisesSchema),
    defaultValues: defaultValuesFromSession(trainingSessionToEdit),
  });

  const { fields, append, remove } = useFieldArray({
    control: form.control,
    name: 'exercises',
  });

  const { user } = useCurrentUser();

  async function handleSubmit(data: StrengthExercisesFormValues) {
    try {
      await apiClient<{ strengthExercises: StrengthTrainingExercise[] }>(
        'PATCH',
        `/training_sessions/${trainingSessionToEdit.id}/strength-exercises`,
        { strengthExercises: data },
      );
    } catch (error) {
      errorToast(UNEXPECTED_ERROR_MESSAGE);
    }
  }

  useEffect(() => {
    if (trainingSessionToEdit.sport_details_type === 'StrengthTrainingSession')
      return;

    errorToast(
      'Strength exercises are only available for strength training sessions.',
    );

    navigate(`/training-sessions/${trainingSessionToEdit.id}/edit`, {
      replace: true,
    });
  }, [
    trainingSessionToEdit.sport_details_type,
    navigate,
    trainingSessionToEdit.id,
  ]);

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
        <Controller
          name="exercises"
          control={form.control}
          render={({ fieldState }) => (
            <Field>
              <FieldLabel htmlFor="log-workout-form-exercises">
                Exercises
              </FieldLabel>
              {fields.map((field, index) => (
                <StrengthTrainingExerciseGroup
                  key={field.id}
                  control={form.control as Control<StrengthExercisesFormValues>}
                  index={index}
                  setValue={
                    form.setValue as UseFormSetValue<StrengthExercisesFormValues>
                  }
                  onRemove={() => remove(index)}
                />
              ))}
              {fieldState.invalid && <FieldError errors={[fieldState.error]} />}
              <Button
                type="button"
                variant="outline"
                onClick={() =>
                  append({
                    name: '',
                    schemes: [
                      blankStrengthExerciseScheme(
                        user?.settings.default_weight_unit ?? 'lbs',
                      ),
                    ],
                  })
                }
              >
                <PlusIcon data-icon="inline-start" /> Add Exercise
              </Button>
            </Field>
          )}
        />
        <Field orientation="horizontal">
          <Button type="submit" disabled={form.formState.isSubmitting}>
            {hasStrengthExercises ? 'Update' : 'Save'}
          </Button>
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
