import { test, expect } from '@playwright/test';
import { LoginPage } from '../pages/LoginPage';
import { TodoPage } from '../pages/TodoPage';

test.use({ storageState: { cookies: [], origins: [] } });

test('logging out and pressing browser back returns to login page', async ({ page }) => {
  const loginPage = new LoginPage(page);
  await loginPage.goto();
  await loginPage.loginAsSeededUser();

  const todoPage = new TodoPage(page);
  await todoPage.logoutButton.click();
  await expect(page.getByTestId('login-page')).toBeVisible();

  await page.goBack();
  await expect(page.getByTestId('login-page')).toBeVisible();
  await expect(page).toHaveURL(/\/$/);
});
