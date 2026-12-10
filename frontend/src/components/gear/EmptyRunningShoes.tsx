import { Link } from 'react-router';
import { cn } from 'cn';
import { buttonVariants } from '@/components/ui/button';
import {
  Empty,
  EmptyHeader,
  EmptyContent,
  EmptyMedia,
  EmptyDescription,
} from '@/components/ui/empty';
import { PlusIcon, SportShoeIcon } from 'lucide-react';

interface EmptyRunningShoesProps {
  activeOrRetired: 'active' | 'retired';
}

export const EmptyRunningShoes = ({
  activeOrRetired,
}: EmptyRunningShoesProps) => {
  return (
    <Empty>
      <EmptyHeader>
        <EmptyMedia
          variant="icon"
          className="size-15 rounded-full bg-rose-400 text-rose-900"
        >
          <SportShoeIcon className="size-10" />
        </EmptyMedia>
        <EmptyDescription>
          No {activeOrRetired} running shoes found
        </EmptyDescription>
      </EmptyHeader>
      {activeOrRetired === 'active' && (
        <EmptyContent>
          <Link
            to="/settings/gear/new"
            className={cn(
              buttonVariants({
                variant: 'default',
                size: 'lg',
              }),
            )}
          >
            <PlusIcon className="h-4 w-4" />
            Add running shoes
          </Link>
        </EmptyContent>
      )}
    </Empty>
  );
};
