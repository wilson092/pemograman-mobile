<?php

namespace App\Filament\Support;

use Illuminate\Http\Client\RequestException;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

trait FastApiAdmin
{
    protected function adminApiGet(string $path): array
    {
        try {
            $response = Http::baseUrl(rtrim((string) config('services.fastapi.base_url'), '/'))
                ->timeout(8)->get($path)->throw()->json();

            return is_array($response) ? $response : [];
        } catch (\Throwable $exception) {
            Log::warning('Admin page failed to fetch FastAPI data', [
                'path' => $path,
                'exception' => $exception->getMessage(),
            ]);

            return [];
        }
    }

    protected function adminApiPost(string $path, array $data): array
    {
        $response = Http::baseUrl(rtrim((string) config('services.fastapi.base_url'), '/'))
            ->timeout(8)->post($path, $data)->throw()->json();

        return is_array($response) ? $response : [];
    }

    protected function adminApiPut(string $path, array $data): array
    {
        $response = Http::baseUrl(rtrim((string) config('services.fastapi.base_url'), '/'))
            ->timeout(8)->put($path, $data)->throw()->json();

        return is_array($response) ? $response : [];
    }

    protected function adminApiDelete(string $path): void
    {
        Http::baseUrl(rtrim((string) config('services.fastapi.base_url'), '/'))
            ->timeout(8)->delete($path)->throw();
    }

    protected function extractApiErrorMessage(\Throwable $exception, string $fallback): string
    {
        if ($exception instanceof RequestException && $exception->response) {
            $detail = $exception->response->json('detail');
            if (is_string($detail) && $detail !== '') {
                return $detail;
            }
        }

        return $fallback;
    }
}
