import { Controller, type UseFormReturn } from 'react-hook-form';
import type { LogTrainingSessionFormValues } from './logTrainingSessionSchemas';

import { Button } from '@/components/ui/button';
import { Field, FieldError, FieldLabel } from '@/components/ui/field';
import { PlusIcon } from 'lucide-react';

interface ShoeFieldsProps {
  form: UseFormReturn<LogTrainingSessionFormValues>;
}

export const ShoeFields = ({ form }: ShoeFieldsProps) => {
  return (
    <Controller
      name="shoes"
      control={form.control}
      render={({ fieldState }) => (
        <Field>
          <FieldLabel htmlFor="log-workout-form-shoes">Shoes</FieldLabel>
          {fieldState.invalid && <FieldError errors={[fieldState.error]} />}
          <Button
            type="button"
            variant="outline"
            onClick={() => console.log('add shoe')}
          >
            <PlusIcon data-icon="inline-start" /> Add Shoe
          </Button>
        </Field>
      )}
    />
  );
};
