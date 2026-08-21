package tech.jason.todo_list.service;

import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import tech.jason.todo_list.dto.TaskRequestDTO;
import tech.jason.todo_list.dto.TaskResponseDTO;
import tech.jason.todo_list.entity.Task;
import tech.jason.todo_list.entity.TaskPriority;
import tech.jason.todo_list.entity.TaskStatus;
import tech.jason.todo_list.exception.TaskNotFoundException;
import tech.jason.todo_list.repository.TaskRepository;

import java.util.List;
import java.util.Optional;

@RequiredArgsConstructor
@Service
public class TaskServiceImpl implements  TaskService{

    private final TaskRepository repository;


    @Override
    public List<TaskResponseDTO> getAllTasks() {
        return repository.findAll()
                .stream()
                .map(TaskResponseDTO::new)
                .toList();
    }

    @Override
    public Optional<Task> findTaskById(long id) {
        return repository.findById(id);
    }

    @Override
    public Task createTask(Task task) {
        return repository.save(task);
    }

    @Override
    public void deleteTaskById(long id) {
        repository.deleteById(id);
    }

    public TaskResponseDTO updateTask(Long id, TaskRequestDTO requestDTO) {
        Task existingTask = repository.findById(id)
                .orElseThrow(() -> new TaskNotFoundException(id));

        existingTask.setTitle(requestDTO.title());
        existingTask.setDescription(requestDTO.description());
        existingTask.setStatus(requestDTO.status());
        existingTask.setPriority(requestDTO.priority());
        existingTask.setDueDate(requestDTO.dueDate());

        Task updatedTask = repository.save(existingTask);
        return new TaskResponseDTO(updatedTask);
    }

}
