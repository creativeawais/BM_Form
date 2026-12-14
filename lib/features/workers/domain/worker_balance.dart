// Result row of the worker_balances(p_month) RPC. Read-only.
class WorkerBalance {
  const WorkerBalance({
    required this.workerId,
    required this.monthlySalary,
    required this.totalAdvances,
    required this.totalSalaryPaid,
    required this.remainingPayable,
  });

  factory WorkerBalance.fromMap(Map<String, dynamic> map) {
    return WorkerBalance(
      workerId: map['worker_id'] as String,
      monthlySalary: (map['monthly_salary'] as num).toDouble(),
      totalAdvances: (map['total_advances'] as num).toDouble(),
      totalSalaryPaid: (map['total_salary_paid'] as num).toDouble(),
      remainingPayable: (map['remaining_payable'] as num).toDouble(),
    );
  }

  final String workerId;
  final double monthlySalary;
  final double totalAdvances;
  final double totalSalaryPaid;
  final double remainingPayable;

  static const zero = WorkerBalance(
    workerId: '',
    monthlySalary: 0,
    totalAdvances: 0,
    totalSalaryPaid: 0,
    remainingPayable: 0,
  );
}
