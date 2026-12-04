import { useId } from 'react';
import { Link } from 'react-router';
import { cn } from 'cn';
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
import { Spinner } from '@/components/ui/spinner';
import { Trash, PencilIcon } from 'lucide-react';
import { isApiError } from '@/lib/fetcher';
import { errorToast } from '@/lib/toasts';
import { isoDateStringToMonthDayString } from '@/lib/utils';
import {
  useDeleteRunningShoe,
  type RunningShoes,
} from '@/hooks/useRunningShoes';

interface RunningShoeCardProps {
  runningShoe: RunningShoes;
}

const UNEXPECTED_ERROR_MESSAGE =
  'An unexpected error occurred while deleting the running shoe, please try again later.';

export const RunningShoeCard = ({ runningShoe }: RunningShoeCardProps) => {
  const { deleteShoe, isDeleting } = useDeleteRunningShoe(runningShoe.id);
  const confirmDeleteLabelId = useId();

  const handleDelete = async () => {
    try {
      await deleteShoe();
    } catch (apiError) {
      if (isApiError(apiError) && apiError.status === 404) {
        errorToast('Running shoe not found');
      } else {
        errorToast(UNEXPECTED_ERROR_MESSAGE);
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

          {runningShoe.date_first_used && (
            <span className="text-muted-foreground text-xs sm:text-sm">
              First used{' '}
              {isoDateStringToMonthDayString(runningShoe.date_first_used)}
            </span>
          )}
          {runningShoe.date_retired && (
            <span className="text-muted-foreground text-xs sm:text-sm">
              Retired {isoDateStringToMonthDayString(runningShoe.date_retired)}
            </span>
          )}
        </div>
      </div>

      <div className="flex flex-row items-center gap-2">
        <Button variant="ghost">Retire</Button>
        <Link
          to={`/running-shoes/${runningShoe.id}/edit`}
          aria-label="Edit training session"
          className={cn(
            buttonVariants({
              variant: 'outline',
              size: 'icon',
            }),
          )}
        >
          <PencilIcon className="text-muted-foreground size-4" />
        </Link>
        <AlertDialog>
          <AlertDialogTrigger
            render={
              <Button
                aria-label="Delete training session"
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
                This will permanently delete the running shoe and all of its
                data.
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
