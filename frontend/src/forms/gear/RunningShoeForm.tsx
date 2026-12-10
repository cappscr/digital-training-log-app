import { Controller, useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { Link, useNavigate } from 'react-router';
import { mutate } from 'swr';

import { Button, buttonVariants } from '@/components/ui/button';
import { RootFormErrorsAlert } from '@/forms/RootFormErrorsAlert';
import { DatePicker } from '@/forms/DatePicker';
import {
  Field,
  FieldDescription,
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

import { UNEXPECTED_ERROR_MESSAGE } from '@/forms/errors';
import { RUNNING_SHOE_BRANDS } from '@/constants/runningShoes';
import type { RunningShoes } from '@/types/runningShoes';
import { apiClient, isApiError } from '@/lib/fetcher';
import { toSentenceCase, toISODateString } from '@/lib/utils';
import { successToast } from '@/lib/toasts';
import { RUNNING_SHOES_KEY } from '@/hooks/useRunningShoes';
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

  const navigate = useNavigate();
  const form = useForm<RunningShoeFormValues>({
    resolver: zodResolver(runningShoeFormSchema),
    defaultValues: defaultValuesFromRunningShoe(runningShoeToEdit),
  });

  async function handleSubmit(data: RunningShoeFormValues) {
    const runningShoeId = runningShoeToEdit?.id ?? crypto.randomUUID();

    try {
      await apiClient<{ runningShoe: RunningShoes }>(
        runningShoeToEdit ? 'PUT' : 'POST',
        runningShoeToEdit
          ? `/running_shoes/${runningShoeId}`
          : '/running_shoes',
        {
          running_shoe: {
            ...data,
            id: runningShoeId,
            date_first_used: data.date_first_used
              ? toISODateString(data.date_first_used)
              : null,
          },
        },
      );
      if (runningShoeToEdit) {
        await mutate(`/running_shoes/${runningShoeId}`);
      }
      await mutate(
        (key) => typeof key === 'string' && key.startsWith(RUNNING_SHOES_KEY),
      );
      successToast(
        `Running shoe ${isEditMode ? 'updated' : 'added'} successfully`,
      );
      navigate('/settings/gear');
    } catch (apiError) {
      if (isApiError(apiError) && apiError.status === 422) {
        const errors = apiError.data?.errors;
        const field = errors?.[0]?.pointer.replace(/^#\/running_shoe\/?/, '');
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
                        className="w-full max-w-xs"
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
                      className="w-full max-w-xs"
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
                      className="w-full max-w-xs"
                      value={field.value ?? ''}
                      onBlur={field.onBlur}
                      onChange={field.onChange}
                    />
                    <FieldDescription>
                      Optional. A colorway or other name that tells this pair
                      apart, such as Volt or Race day.
                    </FieldDescription>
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
                  {isEditMode ? 'Save Shoe' : 'Add Shoe'}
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
