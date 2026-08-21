package tech.jason.todo_list.repository;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;
import tech.jason.todo_list.entity.Task;


@Repository
public interface TaskRepository extends JpaRepository<Task, Long> {


}
