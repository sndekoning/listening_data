import db.procs.batches as b
from db.connection import  get_db

# def test_batch_func():
#     with get_db() as conn:
#         b.sp_open_batch(conn)

#def test_batch_func():
#    with get_db() as conn:
#        b.sp_set_batch_status(conn, batch_id=1, status='failed')

# def test_batch_func():
#     with get_db() as conn:
#         b.sp_close_batch(conn, 1)

def test_batch_flow_success():
    with get_db() as conn:
        batch_no = b.sp_open_batch(conn)
        b.sp_open_batch_step(conn=conn, batch_id=batch_no, step_name='test', source='tests.py')