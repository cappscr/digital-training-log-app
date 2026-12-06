import { Controller, useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { Link } from 'react-router';

import { Button, buttonVariants } from '@/components/ui/button';
import { RootFormErrorsAlert } from '@/forms/RootFormErrorsAlert';
import { DatePicker } from '@/forms/DatePicker';
import {
  Field,
  FieldError,
  FieldLabel,
  FieldGroup,
  FieldSet,
} from '@/components/ui/field';
import {
  Autocomplete,
  AutocompleteContent,
  AutocompleteEmpty,
  AutocompleteList,
  AutocompleteInput,
  AutocompleteItem,
} from '@/components/ui/autocomplete';
import { Input } from '@/components/ui/input';

import { RUNNING_SHOE_BRANDS } from '@/constants/runningShoes';
import type { RunningShoes } from '@/types/runningShoes';
import {
  runningShoeFormSchema,
  type RunningShoeFormValues,
} from './runningShoeSchema';
import { defaultValuesFromRunningShoe } from './runningShoeDefaultValues';

interface RunningShoeFormProps {
  runningShoeToEdit?: RunningShoes | null;
}

const runningShoeFormId = 'running-shoe-form';

export const RunningShoeForm = ({
  runningShoeToEdit,
}: RunningShoeFormProps) => {
  const isEditMode = !!runningShoeToEdit;

  const form = useForm<RunningShoeFormValues>({
    resolver: zodResolver(runningShoeFormSchema),
    defaultValues: defaultValuesFromRunningShoe(runningShoeToEdit),
  });

  async function handleSubmit(data: RunningShoeFormValues) {
    console.log(data);
  }

  return (
    <>
      {form.formState.errors.root && (
        <RootFormErrorsAlert
          errorMessage={form.formState.errors.root.message ?? ''}
        />
      )}
      <form onSubmit={form.handleSubmit(handleSubmit)}>
        <FieldGroup>
          <FieldSet>
            <FieldGroup>
              <Controller
                name="brand"
                control={form.control}
                render={({ field, fieldState }) => (
                  <Field data-invalid={fieldState.invalid}>
                    <FieldLabel htmlFor={`${runningShoeFormId}-brand`}>
                      Brand
                    </FieldLabel>
                    <Autocomplete
                      items={RUNNING_SHOE_BRANDS}
                      value={field.value ?? ''}
                      onValueChange={field.onChange}
                      autoHighlight
                    >
                      <AutocompleteInput
                        id={`${runningShoeFormId}-brand`}
                        className="w-full max-w-48"
                        onBlur={field.onBlur}
                      />

                      <AutocompleteContent>
                        <AutocompleteEmpty>No brands found.</AutocompleteEmpty>
                        <AutocompleteList>
                          {(brand) => (
                            <AutocompleteItem key={brand} value={brand}>
                              {brand}
                            </AutocompleteItem>
                          )}
                        </AutocompleteList>
                      </AutocompleteContent>
                    </Autocomplete>
                    {fieldState.invalid && (
                      <FieldError errors={[fieldState.error]} />
                    )}
                  </Field>
                )}
              />
              <Controller
                name="model"
                control={form.control}
                render={({ field, fieldState }) => (
                  <Field data-invalid={fieldState.invalid}>
                    <FieldLabel htmlFor={`${runningShoeFormId}-model`}>
                      Model
                    </FieldLabel>
                    <Input
                      id={`${runningShoeFormId}-model`}
                      className="w-full max-w-48"
                      value={field.value ?? ''}
                      onBlur={field.onBlur}
                      onChange={field.onChange}
                    />
                    {fieldState.invalid && (
                      <FieldError errors={[fieldState.error]} />
                    )}
                  </Field>
                )}
              />
              <Controller
                name="nickname"
                control={form.control}
                render={({ field, fieldState }) => (
                  <Field data-invalid={fieldState.invalid}>
                    <FieldLabel htmlFor={`${runningShoeFormId}-nickname`}>
                      Nickname
                    </FieldLabel>
                    <Input
                      id={`${runningShoeFormId}-nickname`}
                      className="w-full max-w-48"
                      value={field.value ?? ''}
                      onBlur={field.onBlur}
                      onChange={field.onChange}
                    />
                    {fieldState.invalid && (
                      <FieldError errors={[fieldState.error]} />
                    )}
                  </Field>
                )}
              />
              <DatePicker
                dateName="date_first_used"
                control={form.control}
                formId={runningShoeFormId}
                allowFutureDates={false}
                label="Date First Used"
              />
              <Field orientation="horizontal">
                <Button type="submit" disabled={form.formState.isSubmitting}>
                  {isEditMode ? 'Update' : 'Create'}
                </Button>
                <Link
                  to="/settings/gear"
                  className={buttonVariants({
                    variant: 'outline',
                    size: 'default',
                  })}
                >
                  Cancel
                </Link>
              </Field>
            </FieldGroup>
          </FieldSet>
        </FieldGroup>
      </form>
    </>
  );
};
