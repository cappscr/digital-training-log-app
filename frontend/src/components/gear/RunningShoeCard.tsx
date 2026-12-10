import { useId } from 'react';
import { Link } from 'react-router';
import { cn } from 'cn';
import * as z from 'zod';
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';

import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
  AlertDialogTrigger,
} from '@/components/ui/alert-dialog';
import { Button, buttonVariants } from '@/components/ui/button';
import { Card } from '@/components/ui/card';
import { DatePicker } from '@/forms/DatePicker';
import {
  Dialog,
  DialogClose,
  DialogContent,
  DialogFooter,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
} from '@/components/ui/dialog';
import { Spinner } from '@/components/ui/spinner';
import { Trash, PencilIcon } from 'lucide-react';
import { isApiError } from '@/lib/fetcher';
import { errorToast, successToast } from '@/lib/toasts';
import {
  isoDateStringToMonthDayString,
  parseISODate,
  toISODateString,
} from '@/lib/utils';
import {
  useDeleteRunningShoe,
  useRetireRunningShoe,
} from '@/hooks/useRunningShoes';
import type { RunningShoes } from '@/types/runningShoes';

interface RunningShoeCardProps {
  runningShoe: RunningShoes;
}

const generateUnexpectedErrorMessage = (action: 'deleting' | 'retiring') =>
  `An unexpected error occurred while ${action} the running shoe, please try again later.`;

const retireShoeFormSchema = z.object({
  date_retired: z.date(),
});

export const RunningShoeCard = ({ runningShoe }: RunningShoeCardProps) => {
  const { deleteShoe, isDeleting } = useDeleteRunningShoe(runningShoe.id);
  const { retireShoe, isRetiring } = useRetireRunningShoe(runningShoe.id);
  const confirmDeleteLabelId = useId();
  const confirmRetireLabelId = useId();
  const retireFormId = useId();
  const form = useForm<z.infer<typeof retireShoeFormSchema>>({
    resolver: zodResolver(retireShoeFormSchema),
    defaultValues: {
      date_retired: new Date(),
    },
    mode: 'onTouched',
  });

  const isRetired = runningShoe.date_retired !== null;

  async function onSubmit(data: z.infer<typeof retireShoeFormSchema>) {
    try {
      await retireShoe({
        date_retired: toISODateString(data.date_retired),
      });
      successToast('Running shoe retired successfully');
    } catch (apiError) {
      if (isApiError(apiError) && apiError.status === 404) {
        errorToast('Running shoe not found');
      } else {
        errorToast(generateUnexpectedErrorMessage('retiring'));
      }
    }
  }

  const handleDelete = async () => {
    try {
      await deleteShoe();
      successToast('Running shoe deleted successfully');
    } catch (apiError) {
      if (isApiError(apiError) && apiError.status === 404) {
        errorToast('Running shoe not found');
      } else {
        errorToast(generateUnexpectedErrorMessage('deleting'));
      }
    }
  };

  return (
    <Card
      key={runningShoe.id}
      className="bg-sidebar border-border flex w-full flex-row justify-between border px-4"
    >
      <div className="flex flex-row items-baseline gap-1">
        <div className="flex flex-col gap-1">
          <span className="text-foreground text-base font-medium sm:text-lg">
            {runningShoe.brand} {runningShoe.model}
          </span>
          <span className="text-muted-foreground text-sm sm:text-base">
            {runningShoe.nickname}
          </span>

          <div className="flex flex-row items-center gap-1">
            <span className="text-muted-foreground text-xs sm:text-sm">
              {runningShoe.date_first_used
                ? `First used ${isoDateStringToMonthDayString(runningShoe.date_first_used)}`
                : 'Not used yet'}
            </span>
            {runningShoe.date_first_used && runningShoe.date_retired && (
              <span className="text-muted-foreground text-xs sm:text-sm">
                &middot;
              </span>
            )}
            {runningShoe.date_retired && (
              <span className="text-muted-foreground text-xs sm:text-sm">
                Retired{' '}
                {isoDateStringToMonthDayString(runningShoe.date_retired)}
              </span>
            )}
          </div>
        </div>
      </div>

      <div className="flex flex-row items-center gap-2">
        {!isRetired && (
          <Dialog>
            <form id={retireFormId} onSubmit={form.handleSubmit(onSubmit)}>
              <DialogTrigger
                render={
                  <Button variant="ghost" disabled={isRetiring}>
                    Retire
                  </Button>
                }
              />
              <DialogContent showCloseButton={false}>
                <DialogHeader>
                  <DialogTitle>
                    Retire {runningShoe.nickname ?? ''} {runningShoe.brand}{' '}
                    {runningShoe.model}?
                  </DialogTitle>
                </DialogHeader>
                <DatePicker
                  dateName="date_retired"
                  control={form.control}
                  formId={retireFormId}
                  fromDate={
                    runningShoe.date_first_used
                      ? parseISODate(runningShoe.date_first_used)
                      : undefined
                  }
                  allowFutureDates={false}
                />
                <DialogFooter>
                  <DialogClose
                    render={<Button variant="outline">Cancel</Button>}
                  />
                  <Button
                    type="submit"
                    form={retireFormId}
                    disabled={isRetiring}
                  >
                    {isRetiring && <Spinner data-icon="inline-start" />}
                    <span id={confirmRetireLabelId}>
                      {isRetiring ? 'Retiring...' : 'Retire'}
                    </span>
                  </Button>
                </DialogFooter>
              </DialogContent>
            </form>
          </Dialog>
        )}
        {!isRetired && (
          <Link
            to={`/settings/gear/${runningShoe.id}/edit`}
            aria-label="Edit running shoe"
            className={cn(
              buttonVariants({
                variant: 'outline',
                size: 'icon',
              }),
            )}
          >
            <PencilIcon className="text-muted-foreground size-4" />
          </Link>
        )}
        <AlertDialog>
          <AlertDialogTrigger
            render={
              <Button
                aria-label="Delete running shoe"
                size="icon"
                variant="outline"
                disabled={isDeleting}
              >
                <Trash className="text-muted-foreground size-4" />
              </Button>
            }
          />
          <AlertDialogContent>
            <AlertDialogHeader>
              <AlertDialogTitle>Delete running shoe?</AlertDialogTitle>
              <AlertDialogDescription>
                This will permanently delete the {runningShoe.nickname ?? ''}{' '}
                {runningShoe.brand} {runningShoe.model} and all of its data.
                This action cannot be undone.
              </AlertDialogDescription>
            </AlertDialogHeader>
            <AlertDialogFooter>
              <AlertDialogCancel>Cancel</AlertDialogCancel>
              <AlertDialogAction
                variant="destructive"
                disabled={isDeleting}
                onClick={handleDelete}
                aria-labelledby={confirmDeleteLabelId}
              >
                {isDeleting && <Spinner data-icon="inline-start" />}
                <span id={confirmDeleteLabelId}>
                  {isDeleting ? 'Deleting...' : 'Delete'}
                </span>
              </AlertDialogAction>
            </AlertDialogFooter>
          </AlertDialogContent>
        </AlertDialog>
      </div>
    </Card>
  );
};
