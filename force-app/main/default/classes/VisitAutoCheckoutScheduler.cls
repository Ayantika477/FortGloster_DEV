/**
 * Usecase:
 * Scheduler class to automatically execute Visit auto-checkout process.
 *
 * Execution:
 * - Runs daily at defined time (recommended: 11 PM)
 * - Ensures all pending Visits and Daily Logs are completed
 *
 * Created By - Ayantika Chakraborty
 * Date - 21-03-2026
 */

public with sharing class VisitAutoCheckoutScheduler implements Schedulable {

    public void execute(SchedulableContext sc) {
        VisitAutoCheckoutService.processVisitsAndLogs();
    }
}

// String cron = '0 0 22 * * ?'; // Runs daily at 10 PM
// System.schedule('Visit Auto Checkout Job', cron, new VisitAutoCheckoutScheduler());