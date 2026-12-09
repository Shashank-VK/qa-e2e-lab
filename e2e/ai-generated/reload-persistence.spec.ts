import { test, expect } from '@playwright/test';
import { LoginPage } from '../pages/LoginPage';
import { TodoPage } from '../pages/TodoPage';

test('todo persists after page reload', async ({ page }) => {
  const loginPage = new LoginPage(page);
  await loginPage.goto();
  await loginPage.loginAsSeededUser();

  const todoPage = new TodoPage(page);
  await todoPage.goto();

  const title = 'reload-persistence-Check todo persistence on reload';
  await todoPage.createTodo(title);

  await page.reload();
  await expect(todoPage.pageRoot).toBeVisible();
  await todoPage.expectTodoVisible(title);
});
