import { Link } from 'react-router';
import { cn } from 'cn';
import { PlusIcon } from 'lucide-react';

import { buttonVariants } from '@/components/ui/button';
import { PageTitle } from '@/components/PageTitle';
import { RunningShoeList } from '@/components/gear/RunningShoeList';

export function GearPage() {
  return (
    <>
      <PageTitle pageName="Gear" />
      <section className="mx-auto my-4 flex max-w-3xl flex-1 flex-col justify-center gap-4">
        <div className="flex flex-col gap-2">
          <h1 className="font-heading text-emphasis text-4xl tracking-tight">
            Gear
          </h1>
          <p className="text-muted-foreground text-sm">
            Shoes you can attach to runs later.
          </p>
        </div>
        <RunningShoeList />
      </section>
      <Link
        to="/settings/gear/new"
        className={cn(
          buttonVariants({
            variant: 'default',
            size: 'lg',
          }),
          'fixed right-4 bottom-4 z-40 shadow-lg',
        )}
      >
        <PlusIcon className="h-4 w-4" />
        <span className="sr-only sm:not-sr-only">Add Running Shoes</span>
      </Link>
    </>
  );
}
