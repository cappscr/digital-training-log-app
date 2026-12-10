import useSWR, { mutate } from 'swr';
import useSWRMutation from 'swr/mutation';
import { apiClient, type ApiError } from '@/lib/fetcher';
import type { RunningShoes } from '@/types/runningShoes';

type RunningShoesResponse = {
  running_shoes: RunningShoes[];
};

type RunningShoeResponse = {
  running_shoe: RunningShoes;
};

export const RUNNING_SHOES_KEY = '/running_shoes';

export const useRunningShoes = () => {
  const { data, error, isLoading, mutate } =
    useSWR<RunningShoesResponse>(RUNNING_SHOES_KEY);

  return {
    runningShoes: data?.running_shoes ?? [],
    error,
    isLoading,
    mutate,
  };
};

export const useRunningShoe = (runningShoeId?: string) => {
  const { data, error, isLoading, mutate } = useSWR<RunningShoeResponse>(
    runningShoeId ? `${RUNNING_SHOES_KEY}/${runningShoeId}` : null,
  );

  return {
    runningShoe: data?.running_shoe ?? null,
    error,
    isLoading,
    mutate,
  };
};

export const useDeleteRunningShoe = (runningShoeId: string) => {
  const { trigger, error, isMutating } = useSWRMutation<
    undefined,
    ApiError,
    string
  >(
    `${RUNNING_SHOES_KEY}/${runningShoeId}`,
    (path) => apiClient('DELETE', path),
    {
      populateCache: false,
      revalidate: false,
      onSuccess: async () => {
        await mutate(
          (key) => typeof key === 'string' && key.startsWith(RUNNING_SHOES_KEY),
        );
        await mutate(`${RUNNING_SHOES_KEY}/${runningShoeId}`, undefined, {
          revalidate: false,
        });
      },
    },
  );

  return {
    deleteShoe: trigger,
    error,
    isDeleting: isMutating,
  };
};

const retireRunningShoe = async (
  path: string,
  { arg }: { arg: { date_retired: string } },
): Promise<{ running_shoe: RunningShoes }> => {
  const response = await apiClient<{ running_shoe: RunningShoes }>(
    'POST',
    path,
    {
      retirement: { date_retired: arg.date_retired },
    },
  );
  return response!;
};

export const useRetireRunningShoe = (runningShoeId: string) => {
  const { trigger, error, isMutating } = useSWRMutation<
    { running_shoe: RunningShoes },
    ApiError,
    string,
    { date_retired: string }
  >(`${RUNNING_SHOES_KEY}/${runningShoeId}/retirement`, retireRunningShoe, {
    populateCache: false,
    revalidate: false,
    onSuccess: async () => {
      await mutate(
        (key) => typeof key === 'string' && key.startsWith(RUNNING_SHOES_KEY),
      );
      await mutate(`${RUNNING_SHOES_KEY}/${runningShoeId}`, undefined, {
        revalidate: false,
      });
    },
  });

  return {
    retireShoe: trigger,
    error,
    isRetiring: isMutating,
  };
};
