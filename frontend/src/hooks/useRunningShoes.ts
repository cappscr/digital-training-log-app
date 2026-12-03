import useSWR, { mutate } from 'swr';
import useSWRMutation from 'swr/mutation';
import { apiClient, type ApiError } from '@/lib/fetcher';

export type RunningShoes = {
  id: string;
  brand: string;
  model: string;
  nickname: string;
  date_first_used: string | null;
  date_retired: string | null;
};

type RunningShoesResponse = {
  running_shoes: RunningShoes[];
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
