import db.procs.batches as b
import db.procs.staging as s
from db.connection import  get_db
from time import sleep

# def test_batch_func():
#     with get_db() as conn:
#         b.sp_open_batch(conn)

#def test_batch_func():
#    with get_db() as conn:
#        b.sp_set_batch_status(conn, batch_id=1, status='failed')


# def test_batch_flow_success():
#     _test_steps = [f'test_step_{i}' for i in range(5)]
#     with get_db() as conn:
#         batch_no = b.sp_open_batch(conn)
#         for step in _test_steps:
#             b.sp_open_batch_step(conn=conn, batch_id=batch_no, step_name=step, source='tests.py')
#             sleep(1)
#             b.sp_close_batch_step(conn=conn, batch_id=batch_no, step_name=step)
#         b.sp_close_batch(conn=conn, batch_id=batch_no)

def test_insert_account_inferences() -> None:
    pass