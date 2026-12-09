import { test, expect } from '@playwright/test';
import { LoginPage } from '../pages/LoginPage';

test.use({ storageState: { cookies: [], origins: [] } });

test('opening app.html directly while logged out redirects to login page', async ({ page }) => {
  await page.goto('/app.html');
  await expect(page.getByTestId('login-page')).toBeVisible();
  await expect(page).toHaveURL(/\/$/);
});
