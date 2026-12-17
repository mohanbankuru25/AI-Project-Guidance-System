
import axios from "axios";
import type { InternalAxiosRequestConfig } from "axios";
import { supabase } from "./supabase";

const API_BASE_URL = (
  import.meta.env.VITE_API_BASE_URL ||
  "http://127.0.0.1:8000"
).replace(/\/$/, "");

export const apiClient = axios.create({
  baseURL: API_BASE_URL,
  timeout: 120000,
  headers: {
    "Content-Type": "application/json",
  },
});

// Attach the current Supabase access token.
apiClient.interceptors.request.use(
  async (config: InternalAxiosRequestConfig) => {
    try {
      if (supabase) {
        const {
          data: { session },
          error,
        } = await supabase.auth.getSession();

        if (error) {
          throw error;
        }

        if (session?.access_token) {
          config.headers.Authorization =
            `Bearer ${session.access_token}`;
        }
      }

      return config;
    } catch (error) {
      console.error("API authentication interceptor error:", error);
      return Promise.reject(error);
    }
  }
);

// Centralized API error handling.
export function extractApiError(error: unknown): string {
  if (axios.isAxiosError(error)) {
    if (error.response) {
      const detail = error.response.data?.detail;

      if (typeof detail === "string" && detail.trim()) {
        return detail;
      }

      if (Array.isArray(detail)) {
        return detail
          .map((item) => item.msg || JSON.stringify(item))
          .join("; ");
      }

      return `Server error: ${error.response.status}`;
    }

    if (error.code === "ECONNABORTED") {
      return "The API request timed out. Please try again.";
    }

    return `Cannot connect to backend: ${error.message}`;
  }

  if (error instanceof Error) {
    return error.message;
  }

  return "An unexpected error occurred.";
}

// Download authenticated files.
export async function downloadAuthenticatedFile(
  path: string,
  filename: string
): Promise<void> {
  const response = await apiClient.get(path, {
    responseType: "blob",
  });

  const url = window.URL.createObjectURL(
    new Blob([response.data])
  );

  const link = document.createElement("a");
  link.href = url;
  link.setAttribute("download", filename);

  document.body.appendChild(link);
  link.click();
  link.remove();

  window.URL.revokeObjectURL(url);
}
