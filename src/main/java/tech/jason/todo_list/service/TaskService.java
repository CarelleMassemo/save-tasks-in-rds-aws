package tech.jason.todo_list.service;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import tech.jason.todo_list.dto.TaskResponseDTO;
import tech.jason.todo_list.entity.Task;
import tech.jason.todo_list.entity.TaskPriority;
import tech.jason.todo_list.entity.TaskStatus;

import java.util.List;
import java.util.Optional;

public interface TaskService {

    List<TaskResponseDTO> getAllTasks();

    Optional<Task> findTaskById(long id);

    Task createTask(Task task);

    void deleteTaskById(long id);

}
