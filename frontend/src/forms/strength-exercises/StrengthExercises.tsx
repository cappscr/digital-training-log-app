import {
  Controller,
  useFieldArray,
  type Control,
  type UseFormReturn,
  type UseFormSetValue,
} from 'react-hook-form';
import { PlusIcon } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Field, FieldError, FieldLabel } from '@/components/ui/field';
import { StrengthTrainingExerciseGroup } from './StrengthTrainingExerciseGroup';
import type { StrengthExercisesFormValues } from './strengthExercisesSchema';
import { blankStrengthExerciseScheme } from './strengthExercisesDefaultValues';
import { useCurrentUser } from '@/hooks/useCurrentUser';

interface StrengthExercisesProps {
  form: UseFormReturn<StrengthExercisesFormValues>;
}

export const StrengthExercises = ({ form }: StrengthExercisesProps) => {
  const { fields, append, remove } = useFieldArray({
    control: form.control,
    name: 'exercises',
  });

  const { user } = useCurrentUser();

  return (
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
  );
};
